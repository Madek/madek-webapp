require 'spec_helper'

describe ApplicationController do

  before(:each) do
    AppSetting.first || create(:app_setting)
  end

  it 'root' do
    get :root
    assert_template :root
    assert_response :success
  end

  it 'current user' do
    get :root, session: { user_id: FactoryBot.create(:user).id }
    expect(@controller.current_user).not_to be_nil
  end

end

# Request specs are a group of their own. Inside the controller group above
# they would run with its view stubs, and those would stay on
# ApplicationController for the rest of the process whenever a request ends in
# another controller: every page rendered afterwards would be empty.
describe 'Requests to the application', type: :request do

  before(:each) do
    AppSetting.first || create(:app_setting)
  end

  context 'authentication' do

    it 'error 401 if not logged in' do
      get my_dashboard_path
      assert_response 401
    end

  end

  # The start page answers without sign-in, also as JSON. A sparse request
  # picks properties of the page and nothing else.
  context 'sparse request to the start page' do

    def get_sparse(spec)
      get root_path(format: :json, ___sparse: JSON.generate(spec))
    end

    it 'answers the properties that are asked for' do
      get_sparse(show_login: {}, welcome_message: {})
      assert_response :success
      data = JSON.parse(response.body)
      expect(data.keys).to eq %w(show_login welcome_message)
      expect(data['show_login']).to be true
    end

    it 'answers 400 for a name that is not a property of the page' do
      %w(object_id class settings no_such_property).each do |name|
        get_sparse(name => {})
        assert_response 400
        get_sparse(show_login: {}, name => {})
        assert_response 400
      end
    end

    it 'answers 400 for a specification that is not an object' do
      get_sparse(['show_login'])
      assert_response 400
    end

  end

end
