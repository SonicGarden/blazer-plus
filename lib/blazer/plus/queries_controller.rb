# frozen_string_literal: true

require 'active_support/concern'

module Blazer
  module Plus
    module QueriesController
      extend ActiveSupport::Concern

      DEFAULT_ROW_LIMIT = 5000

      prepended do
        before_action :blazer_danger_actionable!, only: %i[new edit create update destroy]
        # NOTE: Don't reuse blazer_danger_actionable! here. Registering the same method again
        # replaces the callback above and lifts the restriction on new, edit, etc.
        before_action :blazer_force_saved_query!, only: :run
      end

      # NOTE: Support BOM for Excel
      def csv_data(columns, rows, data_source)
        "\xEF\xBB\xBF#{super}"
      end

      # NOTE: Support row_limit setting.
      # Don't check `request.format == :html`: blazer 3.5+ fetches results without an
      # Accept header, so the format is */*. Only CSV download should be unlimited.
      def render_run
        row_limit = Blazer.settings.fetch('row_limit', DEFAULT_ROW_LIMIT)
        @row_limit ||= row_limit if row_limit && !request.format.csv?

        super
      end

      private

      def blazer_danger_actionable!
        blazer_forbidden! unless blazer_danger_actionable?
      end

      # NOTE: Blazer executes params[:statement] as is, so replace it with the saved one.
      # Don't compare them instead: form submission converts newlines to CRLF.
      def blazer_force_saved_query!
        return if blazer_danger_actionable?

        query = Blazer::Query.find_by(id: params[:query_id])
        return blazer_forbidden! unless query

        params[:query_id] = query.id
        params[:statement] = query.statement
        params[:data_source] = query.data_source
      end

      def blazer_danger_actionable?
        actionable_method = Blazer::Plus.blazer_danger_actionable_method
        blazer_user && actionable_method.respond_to?(:call) && actionable_method.call(blazer_user)
      end

      def blazer_forbidden!
        Rails.logger.warn "BlazerQueriesController##{action_name} was forbidden for #{blazer_user.inspect}"
        render plain: '403 Forbidden', status: :forbidden
      end
    end
  end
end
