# frozen_string_literal: true

class ApplicationController < ActionController::Base
  private

  # The role is given by the X-Blazer-Role header. No header means no user.
  def current_user
    request.headers['X-Blazer-Role']&.to_sym
  end
end
