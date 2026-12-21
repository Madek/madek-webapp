module BannerMessage
  extend ActiveSupport::Concern

  included do
    helper_method :banner_message
  end

  private

  def banner_message
    localize(settings.banner_messages).presence if current_user
  end
end
