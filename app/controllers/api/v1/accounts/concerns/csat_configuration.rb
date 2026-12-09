module Api::V1::Accounts::Concerns::CsatConfiguration
  extend ActiveSupport::Concern

  CSAT_CONFIG_DEFAULTS = {
    'display_type' => 'emoji',
    'message' => '',
    'button_text' => 'Please rate us',
    'language' => 'en'
  }.freeze

  private

  def format_csat_config(config)
    formatted = CSAT_CONFIG_DEFAULTS.to_h { |key, default| [key, config[key] || default] }
    formatted[:survey_rules] = {
      'operator' => config.dig('survey_rules', 'operator') || 'contains',
      'values' => config.dig('survey_rules', 'values') || []
    }
    formatted['response_window_days'] = config.fetch('response_window_days', @inbox.csat_response_window_days)
    formatted['fcr_enabled'] = ActiveModel::Type::Boolean.new.cast(config['fcr_enabled']) || false
    formatted['template'] = config['template'] if config['template'].present?
    formatted
  end
end
