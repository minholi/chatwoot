json.id resource.id
csat_survey_response = resource.csat_survey_response
if csat_survey_response
  json.csat_survey_response do
    json.rating csat_survey_response.rating
    json.feedback_message csat_survey_response.feedback_message
    json.resolved csat_survey_response.resolved
  end
else
  json.csat_survey_response nil
end
json.display_type resource.inbox.csat_config.try(:[], 'display_type') || 'emoji'
json.content resource.inbox.csat_config.try(:[], 'message')
json.fcr_enabled resource.inbox.csat_config.try(:[], 'fcr_enabled') == true
json.inbox_avatar_url resource.inbox.avatar_url
json.inbox_name resource.inbox.name
json.locale resource.account.locale
json.conversation_id resource.conversation_id
json.created_at resource.created_at
