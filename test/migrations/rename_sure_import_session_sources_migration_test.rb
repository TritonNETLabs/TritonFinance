require "test_helper"
require Rails.root.join("db/migrate/20261222090000_rename_sure_import_session_sources")

class RenameSureImportSessionSourcesMigrationTest < ActiveSupport::TestCase
  setup do
    @account = accounts(:depository)
  end

  test "up renames the session prefix and leaves other sources alone" do
    session_entry = create_entry("sure_import_session:abc", "Transaction:1")
    provider_entry = create_entry("plaid", "Transaction:2")

    migrate

    assert_equal "triton_finance_import_session:abc", session_entry.reload.source
    assert_equal "plaid", provider_entry.reload.source
  end

  test "up keeps an entry that was imported again under the new name" do
    old_entry = create_entry("sure_import_session:abc", "Transaction:1")
    new_entry = create_entry("triton_finance_import_session:abc", "Transaction:1")

    migrate

    assert_equal "sure_import_session:abc", old_entry.reload.source
    assert_equal "triton_finance_import_session:abc", new_entry.reload.source
  end

  private
    def migrate
      ActiveRecord::Migration.suppress_messages { RenameSureImportSessionSources.new.migrate(:up) }
    end

    def create_entry(source, external_id)
      @account.entries.create!(name: "Imported", date: Date.current, amount: 1, currency: "USD",
        source: source, external_id: external_id, entryable: Transaction.new)
    end
end
