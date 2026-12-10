# Replace the body of request_stk with your existing STK push code (the one the ISP / SMS-credit purchases use).
# Put listing.id inside the account reference so the callback can find it, e.g. "MKT#{listing.id}".
# In your M-Pesa callback, when ResultCode == 0:
#     listing = MarketListing.find_by(id: ref.delete_prefix('MKT'))
#     listing&.mark_paid!(mpesa_receipt_number)
class MarketPayments
  def self.request_stk(listing:, phone:)
    # TODO: call your STK push here, amount: listing.amount_due, reference: "MKT#{listing.id}"
    { message: "Payment request sent to #{phone}. Enter your M-Pesa PIN.", amount: listing.amount_due.to_f }
  end
end