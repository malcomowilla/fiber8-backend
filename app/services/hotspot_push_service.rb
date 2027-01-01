require 'net/http'
require 'googleauth'

class HotspotPushService
  SCOPE = 'https://www.googleapis.com/auth/firebase.messaging'.freeze
  BROADCAST_TTL = '21600s'.freeze # 6 hours: don't deliver old news to a phone that was offline

  class << self
    # Used from Safaricom callbacks / jobs (outside tenant scope), so account_id is explicit.
    # Returns { devices:, delivered: }
    def notify_phone(account_id:, phone:, title:, body:, data: {})
      push_to(tokens_for(account_id, phone), title, body, data)
    rescue => e
      Rails.logger.error "HotspotPushService.notify_phone failed: #{e.message}"
      { devices: 0, delivered: 0 }
    end

    # Admin announcement to every app user of one ISP. Returns { devices:, delivered: }
    def broadcast(account_id:, title:, body:, data: {})
      tokens = ActsAsTenant.without_tenant do
        HotspotAppSession.where(account_id: account_id).where.not(fcm_token: nil).distinct.pluck(:fcm_token)
      end
      push_to(tokens, title, body, data, broadcast: true)
    rescue => e
      Rails.logger.error "HotspotPushService.broadcast failed: #{e.message}"
      { devices: 0, delivered: 0 }
    end

    def tokens_for(account_id, phone)
      last9 = phone.to_s.gsub(/\D/, '')[-9..]
      return [] unless last9

      ActsAsTenant.without_tenant do
        HotspotAppSession.where(account_id: account_id, phone: "0#{last9}")
                         .where.not(fcm_token: nil).distinct.pluck(:fcm_token)
      end
    end

    private

    def push_to(tokens, title, body, data, broadcast: false)
      tokens = tokens.compact.uniq
      delivered = tokens.count { |t| deliver(t, title, body, data, broadcast: broadcast) }
      { devices: tokens.size, delivered: delivered }
    end

    def access_token
      Rails.cache.fetch('fcm_access_token', expires_in: 50.minutes) do
        creds = Google::Auth::ServiceAccountCredentials.make_creds(
          json_key_io: StringIO.new(ENV.fetch('FCM_SERVICE_ACCOUNT_JSON')), scope: SCOPE
        )
        creds.fetch_access_token!['access_token']
      end
    end

    # Never raises: one bad token must not fail (and retry) a whole broadcast.
    def deliver(token, title, body, data, broadcast: false)
      data = data.transform_keys(&:to_s).transform_values(&:to_s)

      android = { priority: 'HIGH', notification: { channel_id: 'hotspot_default' } }
      if broadcast
        android[:ttl] = BROADCAST_TTL
        android[:collapse_key] = 'broadcast'
        # same tag = a repeat replaces the earlier banner instead of stacking
        android[:notification][:tag] = "broadcast_#{data['id']}"
      end

      uri = URI("https://fcm.googleapis.com/v1/projects/#{ENV.fetch('FCM_PROJECT_ID')}/messages:send")
      req = Net::HTTP::Post.new(uri, 'Content-Type' => 'application/json',
                                     'Authorization' => "Bearer #{access_token}")
      req.body = {
        message: {
          token: token,
          notification: { title: title, body: body },
          data: data,
          android: android,
          apns: { payload: { aps: { sound: 'default' } } }
        }
      }.to_json

      res = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 10) { |h| h.request(req) }

      if res.is_a?(Net::HTTPSuccess)
        true
      else
        if res.code.to_i == 404 || res.body.to_s.include?('UNREGISTERED')
          ActsAsTenant.without_tenant { HotspotAppSession.where(fcm_token: token).update_all(fcm_token: nil) }
        else
          Rails.logger.warn "FCM send failed: #{res.code} #{res.body}"
        end
        false
      end
    rescue => e
      Rails.logger.error "FCM deliver error: #{e.class} #{e.message}"
      false
    end
  end
end