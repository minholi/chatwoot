class AddResolvedToCsatSurveyResponses < ActiveRecord::Migration[8.0]
  def change
    # The FCR question is optional: NULL means the customer did not answer it, so this column needs three states.
    add_column :csat_survey_responses, :resolved, :boolean # rubocop:disable Rails/ThreeStateBooleanColumn
  end
end
