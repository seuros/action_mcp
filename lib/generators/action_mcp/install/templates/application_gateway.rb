# frozen_string_literal: true

# Application Gateway - configure your authentication identifiers here
#
# The Gateway reads from request.env keys set by upstream middleware
# (like Warden, Devise, or custom auth middleware) through identifier classes.
#
# ActionMCP provides ready-to-use identifier examples for common authentication patterns.
# You can use them directly or customize them for your needs.

class ApplicationGateway < ActionMCP::Gateway
  # Identifiers are tried in order; the first that resolves wins.
  # `authentication:` in config/mcp.yml picks which of them apply per environment:
  #   warden      - user set by Warden/Devise middleware (request.env["warden"])
  #   devise      - user placed in request.env["devise.user"]
  #   api_key     - User.find_by(api_key:) from Bearer token, X-API-Key header or ?api_key=
  #   none        - anonymous user, for development and test (refused elsewhere)
  identified_by ActionMCP::GatewayIdentifiers::WardenIdentifier,
                ActionMCP::GatewayIdentifiers::DeviseIdentifier,
                ActionMCP::GatewayIdentifiers::ApiKeyIdentifier,
                ActionMCP::GatewayIdentifiers::NoneIdentifier

  # Behind a proxy that sets X-User-ID and strips client copies, add
  # ActionMCP::GatewayIdentifiers::RequestEnvIdentifier and list request_env.

  # Custom identifiers (see examples below) go in the identified_by list above.

  # Override configure_session to persist authentication context on the session.
  # Called after every successful authentication. Tools access it via session.session_data.
  #
  # def configure_session(session)
  #   session.session_data = {
  #     "user_id" => user.id,
  #     "tenant_id" => user.tenant_id
  #   }
  # end
end

# Custom identifier examples - uncomment and customize as needed:

# Example: Custom Warden/Devise identifier
# class CustomUserIdentifier < ActionMCP::GatewayIdentifier
#   identifier :user
#   authenticates :custom_warden
#
#   def resolve
#     user = user_from_middleware
#     raise Unauthorized, "No authenticated user found" unless user
#
#     # Add custom validation
#     raise Unauthorized, "User account suspended" if user.suspended?
#
#     user
#   end
# end

# Example: Custom API Key identifier with rate limiting
# class CustomApiKeyIdentifier < ActionMCP::GatewayIdentifier
#   identifier :user
#   authenticates :custom_api_key
#
#   def resolve
#     api_key = extract_api_key
#     raise Unauthorized, "Missing API key" unless api_key
#
#     user = User.find_by(api_key: api_key)
#     raise Unauthorized, "Invalid API key" unless user
#
#     # Add rate limiting check
#     if rate_limited?(user)
#       raise Unauthorized, "Rate limit exceeded"
#     end
#
#     user
#   end
#
#   private
#
#   def rate_limited?(user)
#     # Implement your rate limiting logic
#     false
#   end
# end

# Example: Admin-only identifier
# class AdminIdentifier < ActionMCP::GatewayIdentifier
#   identifier :admin
#   authenticates :admin_token
#
#   def resolve
#     token = extract_bearer_token
#     raise Unauthorized, "Missing admin token" unless token
#
#     admin = Admin.find_by(access_token: token)
#     raise Unauthorized, "Invalid admin token" unless admin
#
#     raise Unauthorized, "Admin access revoked" unless admin.active?
#
#     admin
#   end
# end
