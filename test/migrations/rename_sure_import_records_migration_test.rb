require "test_helper"
require Rails.root.join("db/migrate/20261216090000_rename_sure_import_records")

# Down puts the old names back, as a database from before the rebrand has
# them; the schema changes roll back with the test's transaction.
class RenameSureImportRecordsMigrationTest < ActiveSupport::TestCase
  setup do
    MobileDevice.instance_variable_set(:@shared_oauth_application, nil)
    @family = families(:dylan_family)
    @import = imports(:triton_finance)
  end

  test "up renames the import class, the session constraint, Financekit resolutions and the mobile client" do
    migrate(:down)
    session_id = insert_import_session("SureImport")
    conflict_id = insert_financekit_conflict("keep_sure")
    mobile_client = Doorkeeper::Application.create!(name: "Sure Mobile", redirect_uri: "sureapp://oauth/callback", scopes: "read_write", confidential: false)
    mobile_token = Doorkeeper::AccessToken.create!(application: mobile_client, resource_owner_id: users(:family_admin).id, scopes: "read_write")
    assert_equal "SureImport", stored_type(@import)

    migrate(:up)

    assert_equal "TritonFinanceImport", stored_type(@import)
    assert_instance_of TritonFinanceImport, Import.find(@import.id)
    assert_equal "TritonFinanceImport", value("SELECT import_type FROM import_sessions WHERE id = #{quote(session_id)}")
    assert_equal "keep_triton_finance", value("SELECT resolution FROM financekit_conflicts WHERE id = #{quote(conflict_id)}")
    assert_equal "TritonFinanceImport", ImportSession.column_defaults["import_type"]
    assert_equal [ "Triton Finance Mobile", MobileDevice::CALLBACK_URL ], mobile_client.reload.values_at(:name, :redirect_uri)
    assert_includes MobileDevice.oauth_access_tokens, mobile_token
    assert_raises(ActiveRecord::StatementInvalid) { insert_import_session("SureImport") }
  end

  test "up leaves a database that already has the new names as it is" do
    session_id = insert_import_session("TritonFinanceImport")

    migrate(:up)

    assert_equal "TritonFinanceImport", stored_type(@import)
    assert_equal "TritonFinanceImport", value("SELECT import_type FROM import_sessions WHERE id = #{quote(session_id)}")
  end

  private
    def migrate(direction)
      ActiveRecord::Migration.suppress_messages { RenameSureImportRecords.new.migrate(direction) }
      ImportSession.reset_column_information
    end

    def stored_type(import)
      value("SELECT type FROM imports WHERE id = #{quote(import.id)}")
    end

    def insert_import_session(import_type)
      value(<<~SQL)
        INSERT INTO import_sessions (family_id, import_type, created_at, updated_at)
        VALUES (#{quote(@family.id)}, #{quote(import_type)}, now(), now()) RETURNING id
      SQL
    end

    def insert_financekit_conflict(resolution)
      item_id = value(<<~SQL)
        INSERT INTO financekit_items (consent, enrollment_digest, enrollment_id, family_id, publisher_id, user_id, created_at, updated_at)
        VALUES ('{}', 'digest', gen_random_uuid(), #{quote(@family.id)}, gen_random_uuid(), #{quote(users(:family_admin).id)}, now(), now())
        RETURNING id
      SQL
      value(<<~SQL)
        INSERT INTO financekit_conflicts (family_id, financekit_item_id, kind, status, resolution, created_at, updated_at)
        VALUES (#{quote(@family.id)}, #{quote(item_id)}, 'transaction_conflict', 'resolved', #{quote(resolution)}, now(), now())
        RETURNING id
      SQL
    end

    def value(sql)
      ActiveRecord::Base.connection.select_value(sql)
    end

    def quote(value)
      ActiveRecord::Base.connection.quote(value)
    end
end
