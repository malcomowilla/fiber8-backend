# Builds double-entry books from the collector's existing records.
# Nothing is stored: journal entries are generated from invoices, payments, withdrawals and manual entries,
# so the books can never disagree with the rest of the app.
class CollectorBooks
  ZONE = CollectorTransaction::ZONE
  ZERO = BigDecimal("0")

  ACCOUNTS = {
    "1000" => ["M-Pesa wallet (held by platform)", :asset],
    "1010" => ["Cash and M-Pesa on hand", :asset],
    "1100" => ["Customer receivables", :asset],
    "2000" => ["Customer advances (prepayments)", :liability],
    "3000" => ["Owner's capital", :equity],
    "3100" => ["Owner's drawings", :equity],
    "4000" => ["Garbage collection fees", :revenue],
    "5100" => ["Platform fees (M-Pesa)", :expense],
    "5200" => ["Fuel", :expense],
    "5300" => ["Wages and casual labour", :expense],
    "5400" => ["Bags and supplies", :expense],
    "5500" => ["Disposal / dumping fees", :expense],
    "5600" => ["Vehicle repairs and maintenance", :expense],
    "5900" => ["Other expenses", :expense]
  }.freeze

  EXPENSE_CATEGORIES = {
    "fuel" => "5200", "wages" => "5300", "bags" => "5400",
    "disposal" => "5500", "repairs" => "5600", "other" => "5900"
  }.freeze

  DEBIT_NORMAL = %i[asset expense].freeze

  Line  = Struct.new(:account, :debit, :credit, :customer_id)
  Entry = Struct.new(:date, :rank, :id, :ref, :memo, :lines)

  def initialize(from:, to:, basis: "cash")
    @from = from
    @to = to
    @basis = basis.to_s == "accrual" ? "accrual" : "cash"
  end

  def accrual? = @basis == "accrual"

  def statements
    {
      from: @from.strftime("%d %b %Y"), to: @to.strftime("%d %b %Y"), basis: @basis,
      incomeStatement: income_statement,
      balanceSheet: balance_sheet,
      trialBalance: trial_balance,
      ledger: ledger,
      journal: journal,
      warnings: warnings
    }
  end

  private

  # ---------- journal (all history up to the end date, so opening balances are right) ----------

  def entries
    @entries ||= begin
      list = []
      list.concat(invoice_entries) if accrual?
      list.concat(payment_entries)
      list.concat(withdrawal_entries)
      list.concat(manual_entries)
      list.select { |e| e.date <= @to }.sort_by { |e| [e.date, e.rank, e.id] }
    end
  end

  def local_date(time)
    time.in_time_zone(ZONE).to_date
  end

  def invoice_entries
    CollectorInvoice.pluck(:id, :number, :issued_on, :total, :collector_customer_id, :customer_name)
      .map do |id, number, on, total, customer_id, name|
        Entry.new(on, 1, id, number, "Invoice to #{name || 'customer'}", [
          Line.new("1100", total, ZERO, customer_id),
          Line.new("4000", ZERO, total, nil)
        ])
      end
  end

  def payment_entries
    credit_account = accrual? ? "1100" : "4000"
    CollectorTransaction.where(kind: "payment", status: "completed")
      .pluck(:id, :created_at, :source, :gross, :fee, :net, :reference, :customer_name, :collector_customer_id)
      .map do |id, at, source, gross, fee, net, ref, name, customer_id|
        paybill = source == "mpesa_paybill"
        lines = []
        if paybill
          lines << Line.new("1000", net, ZERO, nil)
          lines << Line.new("5100", fee, ZERO, nil) if fee.to_d.positive?
        else
          lines << Line.new("1010", gross, ZERO, nil)
        end
        lines << Line.new(credit_account, ZERO, gross, customer_id)
        Entry.new(local_date(at), 2, id, ref.presence || "PAY-#{id}",
                  "Payment from #{name || 'customer'}#{paybill ? '' : ' (cash)'}", lines)
      end
  end

  def withdrawal_entries
  CollectorTransaction.where(kind: "withdrawal", status: %w[pending completed])
    .pluck(:id, :created_at, :net, :phone)
    .map do |id, at, net, phone|
      Entry.new(local_date(at), 3, id, "WD-#{id}", "Withdrawal to #{phone}", [
        Line.new("1010", net, ZERO, nil),
        Line.new("1000", ZERO, net, nil)
      ])
    end
end

  def manual_entries
    CollectorManualEntry.pluck(:id, :kind, :category, :amount, :entry_date, :description)
      .map do |id, kind, category, amount, on, description|
        lines =
          case kind
          when "expense" then [Line.new(EXPENSE_CATEGORIES.fetch(category, "5900"), amount, ZERO, nil), Line.new("1010", ZERO, amount, nil)]
          when "drawing" then [Line.new("3100", amount, ZERO, nil), Line.new("1010", ZERO, amount, nil)]
          else                [Line.new("1010", amount, ZERO, nil), Line.new("3000", ZERO, amount, nil)]
          end
        label = { "expense" => "EXP", "drawing" => "DRW", "capital" => "CAP" }[kind]
        Entry.new(on, 4, id, "#{label}-#{id}", description.presence || kind.capitalize, lines)
      end
  end

  # debit minus credit, per account
  def raw_balances(list)
    totals = Hash.new(ZERO)
    list.each { |e| e.lines.each { |l| totals[l.account] += l.debit - l.credit } }
    totals
  end

  def f(value) = value.to_f.round(2)

  # ---------- statements ----------

  def trial_balance
    b = raw_balances(entries)
    rows = ACCOUNTS.filter_map do |code, (name, _type)|
      v = b[code]
      next if v.zero?

      { code: code, name: name, debit: f(v.positive? ? v : ZERO), credit: f(v.negative? ? -v : ZERO) }
    end
    debit = rows.sum { |r| r[:debit] }.round(2)
    credit = rows.sum { |r| r[:credit] }.round(2)
    { asOf: @to.strftime("%d %b %Y"), rows: rows, totalDebit: debit, totalCredit: credit, balanced: (debit - credit).abs < 0.005 }
  end

  def income_statement
    b = raw_balances(entries.select { |e| e.date >= @from })
    revenue = ACCOUNTS.filter_map { |c, (n, t)| { code: c, name: n, amount: f(-b[c]) } if t == :revenue && !b[c].zero? }
    expenses = ACCOUNTS.filter_map { |c, (n, t)| { code: c, name: n, amount: f(b[c]) } if t == :expense && !b[c].zero? }
    total_revenue = revenue.sum { |r| r[:amount] }.round(2)
    total_expenses = expenses.sum { |r| r[:amount] }.round(2)
    {
      revenue: revenue, totalRevenue: total_revenue,
      expenses: expenses, totalExpenses: total_expenses,
      netProfit: (total_revenue - total_expenses).round(2)
    }
  end

  # Customers who have paid more than they were invoiced are shown as a liability (advances),
  # not netted against other customers' receivables.
  def balance_sheet
    b = raw_balances(entries)
    per_customer = Hash.new(ZERO)
    entries.each { |e| e.lines.each { |l| per_customer[l.customer_id] += l.debit - l.credit if l.account == "1100" } }
    receivables = per_customer.values.select(&:positive?).sum(ZERO)
    advances = -per_customer.values.select(&:negative?).sum(ZERO)

    profit_to_date = -ACCOUNTS.sum(ZERO) { |c, (_n, t)| %i[revenue expense].include?(t) ? b[c] : ZERO }

    assets = [
      { name: ACCOUNTS["1000"][0], amount: f(b["1000"]) },
      { name: ACCOUNTS["1005"][0], amount: f(b["1005"]) },
      { name: ACCOUNTS["1010"][0], amount: f(b["1010"]) },
      { name: ACCOUNTS["1100"][0], amount: f(receivables) }
    ].reject { |r| r[:amount].zero? }
    liabilities = advances.zero? ? [] : [{ name: ACCOUNTS["2000"][0], amount: f(advances) }]
    equity = [
      { name: ACCOUNTS["3000"][0], amount: f(-b["3000"]) },
      { name: "Accumulated profit", amount: f(profit_to_date) },
      { name: ACCOUNTS["3100"][0], amount: f(-b["3100"]) }
    ].reject { |r| r[:amount].zero? }

    ta = assets.sum { |r| r[:amount] }.round(2)
    tl = liabilities.sum { |r| r[:amount] }.round(2)
    te = equity.sum { |r| r[:amount] }.round(2)
    {
      asOf: @to.strftime("%d %b %Y"),
      assets: assets, totalAssets: ta,
      liabilities: liabilities, totalLiabilities: tl,
      equity: equity, totalEquity: te,
      balanced: (ta - tl - te).abs < 0.005
    }
  end

  def ledger
    before = entries.select { |e| e.date < @from }
    during = entries.select { |e| e.date >= @from }
    ACCOUNTS.filter_map do |code, (name, type)|
      sign = DEBIT_NORMAL.include?(type) ? 1 : -1
      opening = sign * raw_balances(before)[code]
      running = opening
      lines = []
      during.each do |e|
        e.lines.each do |l|
          next unless l.account == code

          running += sign * (l.debit - l.credit)
          lines << { date: e.date.strftime("%d %b %Y"), ref: e.ref, memo: e.memo,
                     debit: f(l.debit), credit: f(l.credit), balance: f(running) }
        end
      end
      next if opening.zero? && lines.empty?

      { code: code, name: name, normal: sign == 1 ? "debit" : "credit", opening: f(opening), lines: lines, closing: f(running) }
    end
  end

  def journal
    entries.select { |e| e.date >= @from }.map do |e|
      {
        date: e.date.strftime("%d %b %Y"), ref: e.ref, memo: e.memo,
        lines: e.lines.map { |l| { account: l.account, name: ACCOUNTS[l.account][0], debit: f(l.debit), credit: f(l.credit) } }
      }
    end
  end

  def warnings
    notes = []
    if accrual? && CollectorCustomer.exists? && !CollectorInvoice.where(issued_on: @from..@to).exists?
      notes << "Accrual basis needs invoices. None were issued in this period, so revenue is zero and customer payments show as advances. Generate invoices, or switch to cash basis."
    end
    if raw_balances(entries)["1010"].negative?
      notes << "Cash and M-Pesa on hand is negative. Expenses were recorded before any money reached the owner. Record opening cash as capital introduced, or check the expenses."
    end
    notes
  end
end

