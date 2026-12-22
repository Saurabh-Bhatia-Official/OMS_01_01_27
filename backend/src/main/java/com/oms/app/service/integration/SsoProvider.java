package com.oms.app.service.integration;

import java.util.Map;

/**
 * Integration contract for enterprise SSO providers (SAML 2.0, OIDC / Azure AD / Okta / Google Workspace).
 * Live SSO requires issuer metadata, client ID/secret, and registered callback URLs.
 */
public interface SsoProvider {
    String providerType();

    boolean isConfigured(Map<String, Object> providerConfig);

    String buildAuthorizationUrl(Map<String, Object> providerConfig, String state);
}
