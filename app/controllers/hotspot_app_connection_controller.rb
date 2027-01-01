class HotspotAppConnectionController < HotspotAppController
  # POST /api/app/fcm_token { fcm_token }   (null = push off)
  def fcm_token
    token = params[:fcm_token].presence
    if token
      # One device = one registration, so it can never get the same push twice.
      ActsAsTenant.without_tenant do
        HotspotAppSession.where(fcm_token: token).where.not(id: @app_session.id).update_all(fcm_token: nil)
      end
    end
    @app_session.update!(fcm_token: token)
    head :no_content
  end

  # GET /api/app/status?ip=&mac=
  # Which of this customer's vouchers are online right now, and is this phone one of them.
  def status
    ip  = params[:ip].to_s.strip
    mac = params[:mac].to_s.upcase.strip

    sessions = customer_sessions.map do |s|
      s.merge(this_device: (ip.present? && s[:ip] == ip) || (mac.present? && s[:mac] == mac))
    end

    render json: { online: sessions.any? { |s| s[:this_device] }, sessions: sessions }
  end

  # POST /api/app/disconnect { voucher, mac? }
  # mac given = log out that one device. No mac = log out every device on the voucher.
  def disconnect
    voucher = HotspotVoucher.where(phone: @candidates, voucher: params[:voucher].to_s.strip).first
    return render json: { error: 'Voucher not found' }, status: :not_found unless voucher

    mac = params[:mac].to_s.upcase.strip
    removed = 0
    errors = []

    NasRouter.all.each do |nas|
      client = nil
      begin
        client = RouterosApiClient.new(nas.ip_address, nas.username.to_s, nas.password.to_s, timeout: 5)
        client.connect

        reply = client.talk(['/ip/hotspot/active/print', "?user=#{voucher.voucher}"])
        reply.select { |s| s.first == '!re' }.each do |sentence|
          row = sentence_to_hash(sentence)
          next if mac.present? && row['mac-address'].to_s.upcase != mac
          next if row['.id'].blank?

          res = client.talk(['/ip/hotspot/active/remove', "=.id=#{row['.id']}"])
          if res.last.first == '!trap'
            errors << (res.last.find { |w| w.start_with?('=message=') }&.sub('=message=', '') || 'Router error')
          else
            removed += 1
          end
        end
      rescue Errno::ETIMEDOUT, IO::TimeoutError
        errors << "#{nas.name}: timed out"
      rescue Errno::ECONNREFUSED, Errno::EHOSTUNREACH, SocketError => e
        errors << "#{nas.name}: unreachable (#{e.message})"
      rescue StandardError => e
        errors << "#{nas.name}: #{e.message}"
      ensure
        client&.close
      end
    end

    Rails.cache.delete(sessions_cache_key)

    if removed.positive?
      if mac.blank?
        HotspotVoucherChannel.broadcast_to(ActsAsTenant.current_tenant, {
          type: 'voucher_online', is_online: false, voucher: voucher, id: voucher.id
        })
      end
      render json: { message: 'You have been logged out.', removed: removed }
    elsif errors.any?
      Rails.logger.info "app disconnect #{voucher.voucher}: #{errors.join('; ')}"
      render json: { error: 'Could not reach the router. Please try again.' }, status: :unprocessable_entity
    else
      render json: { error: 'This voucher is not online right now.' }, status: :unprocessable_entity
    end
  end

  private

  def sessions_cache_key
    "app_sessions_#{ActsAsTenant.current_tenant.id}_#{@phone}"
  end

  # Active hotspot sessions on the customer's latest valid vouchers (all of this ISP's routers).
  def customer_sessions
    Rails.cache.fetch(sessions_cache_key, expires_in: 8.seconds) do
      vouchers = HotspotVoucher.where(phone: @candidates).where.not(status: 'expired')
                               .order(created_at: :desc).limit(8).to_a
      by_code = vouchers.index_by(&:voucher)
      out = []

      unless by_code.empty?
        NasRouter.all.each do |nas|
          client = nil
          begin
            client = RouterosApiClient.new(nas.ip_address, nas.username.to_s, nas.password.to_s, timeout: 3)
            client.connect

            by_code.each do |code, v|
              reply = client.talk(['/ip/hotspot/active/print', "?user=#{code}"])
              reply.select { |s| s.first == '!re' }.each do |sentence|
                row = sentence_to_hash(sentence)
                out << {
                  voucher: code,
                  package: v.package,
                  expires_at: v.expiration&.iso8601,
                  mac: row['mac-address'].to_s.upcase,
                  ip: row['address'].to_s,
                  uptime: row['uptime'].to_s
                }
              end
            end
          rescue StandardError => e
            Rails.logger.info "app status: router #{nas.ip_address}: #{e.class} #{e.message}"
          ensure
            client&.close
          end
        end
      end

      out
    end
  end
end