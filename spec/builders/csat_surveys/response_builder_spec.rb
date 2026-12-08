require 'rails_helper'

describe CsatSurveys::ResponseBuilder do
  let(:message) do
    create(
      :message, content_type: :input_csat,
                content_attributes: { 'submitted_values': { 'csat_survey_response': { 'rating': 5, 'feedback_message': 'hello' } } }
    )
  end

  describe '#perform' do
    it 'creates a new csat survey response' do
      csat_survey_response = described_class.new(
        message: message
      ).perform

      expect(csat_survey_response.valid?).to be(true)
    end

    it 'updates the value of csat survey response if response already exists' do
      existing_survey_response = create(:csat_survey_response, message: message)
      csat_survey_response = described_class.new(
        message: message
      ).perform

      expect(csat_survey_response.id).to eq(existing_survey_response.id)
      expect(csat_survey_response.rating).to eq(5)
    end

    it 'leaves resolved empty when only the rating is submitted' do
      csat_survey_response = described_class.new(message: message).perform

      expect(csat_survey_response.resolved).to be_nil
    end

    [true, false].each do |resolved|
      it "stores resolved as #{resolved} when the FCR question is answered" do
        message.update!(
          content_attributes: { submitted_values: { csat_survey_response: { rating: 4, resolved: resolved } } }
        )

        csat_survey_response = described_class.new(message: message).perform

        expect(csat_survey_response.resolved).to be(resolved)
        expect(csat_survey_response.rating).to eq(4)
      end
    end
  end
end
