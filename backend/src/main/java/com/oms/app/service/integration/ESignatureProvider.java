package com.oms.app.service.integration;

/**
 * Integration contract for external E-Signature providers (e.g. DocuSign, Adobe Sign, Zoho Sign).
 * Live external envelope creation requires provider API credentials.
 */
public interface ESignatureProvider {
    record EnvelopeResult(String envelopeId, String status, String signingUrl) {}

    boolean isConfigured();

    EnvelopeResult createEnvelope(String fileName, String documentUrl, String signerName, String signerEmail, String message);
}
