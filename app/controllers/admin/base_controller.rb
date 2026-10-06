module Admin
  class BaseController < ApplicationController
    layout "admin"

    include AdminAuthorization
  end
end
