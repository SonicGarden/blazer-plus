# frozen_string_literal: true

require 'rack/test'
require_relative '../../dummy/config/application'

RSpec.describe Blazer::QueriesController do
  include Rack::Test::Methods

  def app
    Rails.application
  end

  def login_as(role)
    header 'X-Blazer-Role', role
  end

  def expect_forbidden
    expect(last_response.status).to eq(403)
    expect(last_response.body).to eq('403 Forbidden')
  end

  let(:danger_actionable_method) { ->(user) { user == :admin } }
  let(:statement) { "SELECT 'saved-' || {name} AS value" }
  let(:query) { Blazer::Query.create!(name: 'Saved', statement: statement, data_source: 'main') }
  let(:run_params) { { query_id: query.id, statement: query.statement, data_source: 'main', variables: { name: 'foo' } } }
  let(:arbitrary_params) { { statement: "SELECT 'arbitrary' AS value", data_source: 'main' } }

  around do |example|
    original = Blazer::Plus.blazer_danger_actionable_method
    Blazer::Plus.blazer_danger_actionable_method = danger_actionable_method
    example.run
  ensure
    Blazer::Plus.blazer_danger_actionable_method = original
  end

  context 'when the user is not permitted' do
    before { login_as 'member' }

    it 'runs a saved query with variables' do
      post '/blazer/queries/run', run_params

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include('saved-foo')
    end

    it 'downloads a saved query as CSV' do
      post '/blazer/queries/run.csv', run_params

      expect(last_response.status).to eq(200)
      expect(last_response.body.b).to eq("\xEF\xBB\xBFvalue\nsaved-foo\n".b)
    end

    it 'forbids arbitrary SQL without query_id' do
      post '/blazer/queries/run', arbitrary_params

      expect_forbidden
    end

    it 'forbids arbitrary SQL with an unknown query_id' do
      post '/blazer/queries/run', arbitrary_params.merge(query_id: query.id + 1)

      expect_forbidden
    end

    it 'runs the saved SQL even if another SQL is submitted' do
      post '/blazer/queries/run', run_params.merge(arbitrary_params)

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include('saved-foo')
      expect(last_response.body).not_to include('arbitrary')
    end

    it 'does not use the submitted data source when the saved one is empty' do
      query.update!(data_source: nil)

      expect { post '/blazer/queries/run', run_params }.to raise_error(Blazer::Error, /Unknown data source/)
    end

    it 'forbids the other dangerous actions' do
      attributes = { query: { name: 'Changed', statement: 'SELECT 1', data_source: 'main' } }
      path = "/blazer/queries/#{query.id}"

      [
        -> { get '/blazer/queries/new' },
        -> { get "#{path}/edit" },
        -> { post '/blazer/queries', attributes },
        -> { patch path, attributes },
        -> { delete path },
      ].each do |request|
        request.call
        expect_forbidden
      end
      expect(Blazer::Query.where(name: 'Changed')).to be_empty
      expect(query.reload.statement).to eq(statement)
    end
  end

  context 'when the user is permitted' do
    before { login_as 'admin' }

    it 'runs arbitrary SQL' do
      post '/blazer/queries/run', arbitrary_params

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include('arbitrary')
    end

    it 'runs the submitted SQL even if query_id is given' do
      post '/blazer/queries/run', run_params.merge(arbitrary_params)

      expect(last_response.status).to eq(200)
      expect(last_response.body).to include('arbitrary')
    end
  end

  context 'when there is no user' do
    it 'forbids arbitrary SQL' do
      post '/blazer/queries/run', arbitrary_params

      expect_forbidden
    end
  end

  context 'when blazer_danger_actionable_method is not set' do
    let(:danger_actionable_method) { nil }

    it 'forbids arbitrary SQL' do
      login_as 'admin'
      post '/blazer/queries/run', arbitrary_params

      expect_forbidden
    end
  end
end
