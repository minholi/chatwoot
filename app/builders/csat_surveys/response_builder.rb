class CsatSurveys::ResponseBuilder
  pattr_initialize [:message]

  def perform
    raise 'Invalid Message' unless message.input_csat?

    survey_answers = message.content_attributes.dig('submitted_values', 'csat_survey_response') || {}
    return if survey_answers['rating'].blank?

    process_csat_response(message.conversation, survey_answers)
  end

  private

  def process_csat_response(conversation, survey_answers)
    csat_survey_response = message.csat_survey_response || CsatSurveyResponse.new(
      message_id: message.id, account_id: message.account_id, conversation_id: message.conversation_id,
      contact_id: conversation.contact_id, assigned_agent: conversation.assignee
    )
    csat_survey_response.rating = survey_answers['rating']
    csat_survey_response.feedback_message = survey_answers['feedback_message']
    csat_survey_response.resolved = ActiveModel::Type::Boolean.new.cast(survey_answers['resolved'])
    csat_survey_response.save!
    csat_survey_response
  end
end
