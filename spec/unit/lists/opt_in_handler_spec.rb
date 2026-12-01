# frozen_string_literal: true

require 'spec_helper'

describe 'The method generate_hash' do
  before do
    @mailing_list = 'mylist@example.com'
    @secret_app_id = 'mysupersecretpassword'
    @recipient_address = 'bob@example.com'
    @precalculated_hash =
      "eyJoIjoiMmY3ZmY1MzFlOGJmMjA0OWNhMTI3ZmU4ZTQyNjZkOTljYzhkMTdk%0AMiIsInAiOiJleUpzSWpv\
aWJYbHNhWE4wUUdWNFlXMXdiR1V1WTI5dElpd2lj%0AaUk2SW1KdllrQmxlR0Z0Y0d4bExtTnZcbmJTSjlcbiJ9%0A"
  end

  it 'generates a web safe hash for the recipient wishing to subscribe' do
    my_hash = Mailgun::OptInHandler.generate_hash(@mailing_list, @secret_app_id, @recipient_address)

    expect(my_hash).to eq(@precalculated_hash)
  end

  it 'generates a web safe hash for the recipient wishing to subscribe' do
    validate_result = Mailgun::OptInHandler.validate_hash(@secret_app_id, @precalculated_hash)

    expect(validate_result.length).to eq(2)
    expect(validate_result['recipient_address']).to eq(@recipient_address)
    expect(validate_result['mailing_list']).to eq(@mailing_list)
  end
end

describe 'Opt-in hashes for addresses with special characters' do
  let(:mailing_list) { 'mylist@example.com' }
  let(:secret_app_id) { 'mysupersecretpassword' }

  # 'bob~x@example.com' base64-encodes to an inner payload containing '+', which a
  # second CGI.unescape turned into a space (issue #407).
  ['bob~x@example.com', 'a+b@example.com', "o'brien@example.com", 'tilde~~~@example.com'].each do |address|
    it "round-trips #{address}" do
      hash = Mailgun::OptInHandler.generate_hash(mailing_list, secret_app_id, address)
      result = Mailgun::OptInHandler.validate_hash(secret_app_id, hash)

      expect(result).to eq('recipient_address' => address, 'mailing_list' => mailing_list)
    end
  end

  it 'rejects a hash validated with the wrong secret' do
    hash = Mailgun::OptInHandler.generate_hash(mailing_list, secret_app_id, 'bob~x@example.com')

    expect(Mailgun::OptInHandler.validate_hash('wrong-secret', hash)).to be(false)
  end
end
