# frozen_string_literal: true

class BookFlightTool < ApplicationMCPTool
  tool_name "book_flight"
  description "Books a flight after the user consents, asking for the seat"

  requires_consent!
  asks_for_input!

  def perform
    seat = request_input!(
      prompt: "Which seat?",
      requested_schema: { type: "object", properties: { seat: { type: "string" } }, required: [ "seat" ] }
    )
    return render(text: "Booking cancelled") unless seat[:action] == "accept"

    render(text: "Booked seat #{seat[:content][:seat]}")
  end
end
