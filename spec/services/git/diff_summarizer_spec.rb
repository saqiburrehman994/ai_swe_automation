require "rails_helper"

RSpec.describe Git::DiffSummarizer do
  it "flags when the diff touches db/migrate/" do
    result = described_class.call(["app/models/user.rb", "db/migrate/20260101_add_foo.rb"])

    expect(result.contains_migrations?).to be true
    expect(result.changed_files).to eq(["app/models/user.rb", "db/migrate/20260101_add_foo.rb"])
  end

  it "does not flag when no migration files changed" do
    result = described_class.call(["app/models/user.rb"])
    expect(result.contains_migrations?).to be false
  end
end
