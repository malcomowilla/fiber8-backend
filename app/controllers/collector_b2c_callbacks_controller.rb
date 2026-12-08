# Safaricom calls these two URLs after a B2C payout. No login here, so every call is checked
# against the secret token in the URL. Unknown or forged calls get a plain 200 and change nothing.
class CollectorB2cCallbacksController < ApplicationController
  skip_before_action :verify_authenticity_token, raise: false
  skip_before_action :enforce_ip_allowlist, raise: false

  # POST /api/collector/b2c/result/:token
  def finished
    r = parse_result
    tx = find_transaction(r["OriginatorConversationID"])
    return head :ok unless tx

    ActsAsTenant.with_tenant(tx.account) do
      if r["ResultCode"].to_i.zero?
        items = Array(r.dig("ResultParameters", "ResultParameter"))
        value = ->(key) { items.find { |p| p["Key"] == key }&.dig("Value") }

        if value.call("TransactionAmount").to_d == tx.net
          CollectorTransaction.complete_withdrawal!(tx, receipt: value.call("TransactionReceipt"))
        else
          tx.update_columns(failure_reason: "Amount mismatch, check manually.")
          Rails.logger.error "B2C amount mismatch for #{tx.id}: #{r}"
        end
      else
        CollectorTransaction.fail_withdrawal!(tx, r["ResultDesc"].presence || "M-Pesa could not complete the payout")
      end
    end
    head :ok
  end

  # POST /api/collector/b2c/timeout/:token
  # Safaricom could not process in time. The outcome is unknown, so the withdrawal stays pending
  # (money stays held) until someone checks the M-Pesa statement.
  def timed_out
    tx = find_transaction(parse_result["OriginatorConversationID"])
    if tx && tx.status == "pending"
      tx.update_columns(failure_reason: "M-Pesa timed out. Check your M-Pesa messages before trying again.")
    end
    head :ok
  end

  private

  def parse_result
    body = JSON.parse(request.body.read) rescue {}
    body["Result"] || {}
  end

  def find_transaction(conversation_id)
    return nil if conversation_id.blank?

    expected = CollectorTransaction.callback_token(conversation_id)
    return nil unless ActiveSupport::SecurityUtils.secure_compare(expected, params[:token].to_s)

    ActsAsTenant.without_tenant { CollectorTransaction.find_by(conversation_id: conversation_id, kind: "withdrawal") }
  end
end