require "csv"

class CollectorAccountingController < ApplicationController
  include CollectorAuth

  # GET /api/collector/accounting?period=month&month=2026-12&basis=cash|accrual
  def show
    render json: payload
  end

  # GET /api/collector/accounting/export?...&kind=pack|income_statement|balance_sheet|trial_balance|ledger|journal
  def export
    data = payload
    kind = %w[income_statement balance_sheet trial_balance ledger journal].include?(params[:kind]) ? params[:kind] : "pack"
    all = kind == "pack"

    csv = CSV.generate do |c|
      c << ["TakaCollect books", data[:company]]
      c << ["Period", "#{data[:from]} to #{data[:to]}"]
      c << ["Basis", data[:basis] == "accrual" ? "Accrual" : "Cash"]
      c << ["Currency", "KSh"]
      c << ["Generated", Time.find_zone(CollectorTransaction::ZONE).now.strftime("%d %b %Y %H:%M")]
      data[:warnings].each { |w| c << ["Note", w] }
      c << []
      income_csv(c, data[:incomeStatement]) if all || kind == "income_statement"
      balance_csv(c, data[:balanceSheet]) if all || kind == "balance_sheet"
      trial_csv(c, data[:trialBalance]) if all || kind == "trial_balance"
      ledger_csv(c, data[:ledger]) if all || kind == "ledger"
      journal_csv(c, data[:journal]) if all || kind == "journal"
    end

    send_data "\uFEFF" + csv, filename: "takacollect-books-#{@slug}-#{kind}.csv", type: "text/csv; charset=utf-8"
  end

  private

  def payload
    resolve_period
    CollectorBooks.new(from: @from, to: @to, basis: params[:basis]).statements
                  .merge(title: @title, company: ActsAsTenant.current_tenant.company_name)
  end

  def resolve_period
    today = Time.find_zone(CollectorTransaction::ZONE).today
    if params[:period] == "year"
      year = params[:year].to_i
      year = today.year unless year.between?(2020, 2100)
      @from = Date.new(year, 1, 1)
      @to = Date.new(year, 12, 31)
      @title = "Year #{year}"
      @slug = year.to_s
    else
      match = params[:month].to_s.match(/\A(\d{4})-(\d{2})\z/)
      year, month = match ? [match[1].to_i, match[2].to_i] : [today.year, today.month]
      year, month = today.year, today.month unless month.between?(1, 12) && year.between?(2020, 2100)
      @from = Date.new(year, month, 1)
      @to = @from.end_of_month
      @title = @from.strftime("%B %Y")
      @slug = @from.strftime("%Y-%m")
    end
  end

  def income_csv(c, s)
    c << ["INCOME STATEMENT"]
    c << ["Account", "KSh"]
    c << ["Revenue"]
    s[:revenue].each { |r| c << ["#{r[:code]} #{r[:name]}", r[:amount]] }
    c << ["Total revenue", s[:totalRevenue]]
    c << ["Expenses"]
    s[:expenses].each { |r| c << ["#{r[:code]} #{r[:name]}", r[:amount]] }
    c << ["Total expenses", s[:totalExpenses]]
    c << ["Net profit", s[:netProfit]]
    c << []
  end

  def balance_csv(c, s)
    c << ["BALANCE SHEET (STATEMENT OF FINANCIAL POSITION) as at #{s[:asOf]}"]
    c << ["Item", "KSh"]
    c << ["Assets"]
    s[:assets].each { |r| c << [r[:name], r[:amount]] }
    c << ["Total assets", s[:totalAssets]]
    c << ["Liabilities"]
    s[:liabilities].each { |r| c << [r[:name], r[:amount]] }
    c << ["Total liabilities", s[:totalLiabilities]]
    c << ["Equity"]
    s[:equity].each { |r| c << [r[:name], r[:amount]] }
    c << ["Total equity", s[:totalEquity]]
    c << ["Balanced", s[:balanced] ? "Yes" : "NO, check entries"]
    c << []
  end

  def trial_csv(c, s)
    c << ["TRIAL BALANCE as at #{s[:asOf]}"]
    c << ["Code", "Account", "Debit", "Credit"]
    s[:rows].each { |r| c << [r[:code], r[:name], r[:debit], r[:credit]] }
    c << ["", "Total", s[:totalDebit], s[:totalCredit]]
    c << []
  end

  def ledger_csv(c, accounts)
    c << ["GENERAL LEDGER"]
    accounts.each do |a|
      c << ["#{a[:code]} #{a[:name]}", "Normal balance: #{a[:normal]}"]
      c << ["Date", "Reference", "Description", "Debit", "Credit", "Balance"]
      c << ["", "", "Opening balance", "", "", a[:opening]]
      a[:lines].each { |l| c << [l[:date], safe(l[:ref]), safe(l[:memo]), l[:debit], l[:credit], l[:balance]] }
      c << ["", "", "Closing balance", "", "", a[:closing]]
      c << []
    end
  end

  def journal_csv(c, entries)
    c << ["GENERAL JOURNAL"]
    c << ["Date", "Reference", "Description", "Account", "Debit", "Credit"]
    entries.each do |e|
      e[:lines].each_with_index do |l, i|
        c << [i.zero? ? e[:date] : "", i.zero? ? safe(e[:ref]) : "", i.zero? ? safe(e[:memo]) : "",
              "#{l[:account]} #{l[:name]}", l[:debit].zero? ? nil : l[:debit], l[:credit].zero? ? nil : l[:credit]]
      end
    end
    c << []
  end

  # stops Excel from running text such as =HYPERLINK(...) typed into a customer name
  def safe(value)
    text = value.to_s
    text.match?(/\A[=+\-@\t\r]/) ? "'#{text}" : text
  end
end