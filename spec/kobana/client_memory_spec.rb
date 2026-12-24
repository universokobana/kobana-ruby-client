# frozen_string_literal: true

RSpec.describe Kobana::Client do
  let(:client) { described_class.new(api_token: "token", environment: :sandbox) }

  it "returns the same bound class for the same client" do
    expect(client.charge.bank_billet).to equal(client.charge.bank_billet)
  end

  it "binds a different class to each client" do
    other = described_class.new(api_token: "other", environment: :sandbox)

    expect(client.charge.pix).not_to equal(other.charge.pix)
    expect(client.charge.pix.client).to equal(client)
    expect(other.charge.pix.client).to equal(other)
  end

  it "does not mix resources of the same client" do
    expect(client.charge.pix.superclass).to eq(Kobana::Resources::Charge::Pix)
    expect(client.charge.bank_billet.superclass).to eq(Kobana::Resources::Charge::BankBillet)
  end

  it "does not keep discarded clients alive" do
    count = 200
    count.times { described_class.new(api_token: "token", environment: :sandbox).charge.bank_billet.connection }
    3.times { GC.start }

    # The GC is conservative and may keep a few; the leak kept all of them.
    expect(ObjectSpace.each_object(described_class).count).to be < count / 2
  end
end
