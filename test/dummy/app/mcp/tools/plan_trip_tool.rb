# frozen_string_literal: true

class PlanTripTool < ApplicationMCPTool
  tool_name "plan_trip"
  description "Plans a trip, asking the user for the destination and party size"

  task_support :optional
  asks_for_input!

  def perform
    destination = request_input!(
      prompt: "Where to?",
      requested_schema: { type: "object", properties: { city: { type: "string" } }, required: [ "city" ] }
    )
    return render(text: "Trip cancelled") unless destination[:action] == "accept"

    party = request_input!(
      prompt: "How many travelers?",
      requested_schema: { type: "object", properties: { travelers: { type: "integer" } }, required: [ "travelers" ] }
    )
    return render(text: "Trip cancelled") unless party[:action] == "accept"

    render(text: "Trip to #{destination[:content][:city]} for #{party[:content][:travelers]}")
  end
end
