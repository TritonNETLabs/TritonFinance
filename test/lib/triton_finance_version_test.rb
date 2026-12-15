require "test_helper"

class TritonFinanceVersionTest < ActiveSupport::TestCase
  test "source checkouts without generated metadata have a valid development version" do
    path = Rails.root.join(".triton-finance-version")
    Rails.root.stubs(:join).with(".triton-finance-version").returns(path)
    path.stubs(:read).raises(Errno::ENOENT)
    TritonFinance.stubs(:commit_sha).returns("abc123def")
    assert_equal "0.0.0-dev.abc123def", TritonFinance.version.to_s
    assert TritonFinance.version.prerelease?
  end

  test "blank metadata preserves the commit and missing commits use unknown" do
    path = Rails.root.join(".triton-finance-version")
    Rails.root.stubs(:join).with(".triton-finance-version").returns(path)
    [ "", " \n" ].each do |content|
      path.stubs(:read).returns(content)
      TritonFinance.stubs(:commit_sha).returns("123abc")
      assert_equal "0.0.0-dev.123abc", TritonFinance.version.to_s
      TritonFinance.stubs(:commit_sha).returns(nil)
      assert_equal "0.0.0-dev.unknown", TritonFinance.version.to_s
    end
    path.stubs(:read).raises(Errno::ENOENT)
    assert_equal "0.0.0-dev.unknown", TritonFinance.version.to_s
  end

  test "packaged applications report the generated release identity" do
    path = Rails.root.join(".triton-finance-version")
    Rails.root.stubs(:join).with(".triton-finance-version").returns(path)
    path.stubs(:read).returns("2026.10.28\n")
    assert_equal "2026.10.28", TritonFinance.version.to_s
    assert_equal "v2026.10.28", TritonFinance.version.to_release_tag
    assert_not TritonFinance.version.prerelease?
  end
end
