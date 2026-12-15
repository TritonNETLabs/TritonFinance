module DemoMfaRestriction
  extend ActiveSupport::Concern

  included do
    helper_method :demo_family_mfa_restricted?
  end

  private
    def demo_family_mfa_restricted?
      # Include the deployment domain so an alternate host cannot bypass the
      # restriction on a tritonfinance.example installation. Do not match lookalike domains.
      triton_finance_domain = [ request.host, ENV["APP_DOMAIN"] ].compact.any? do |value|
        host = value.downcase.delete_suffix(".")
        host == "tritonfinance.example" || host.end_with?(".tritonfinance.example")
      end
      return false unless triton_finance_domain && Current.family

      # The generator marks demo subscriptions independently of editable user
      # emails and their encrypted/legacy storage representation.
      Current.family.subscription&.synthetic? || false
    end

    def require_mfa_enrollment_allowed
      return unless demo_family_mfa_restricted?

      respond_to do |format|
        format.html { redirect_to settings_security_path, alert: t("mfa.demo_family_restricted") }
        format.json { render json: { error: t("mfa.demo_family_restricted") }, status: :forbidden }
        format.any { head :forbidden }
      end
    end
end
