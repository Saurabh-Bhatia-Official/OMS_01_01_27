package com.oms.app.payment;

import com.oms.app.exception.ApiException;
import org.springframework.http.HttpStatus;

/**
 * Dedicated exception for payment gateway failures, keeping gateway error handling
 * decoupled from subscription business logic.
 */
public class PaymentGatewayException extends ApiException {

    private final String provider;
    private final String errorCode;

    public PaymentGatewayException(HttpStatus status, String provider, String errorCode, String message) {
        super(status, message);
        this.provider = provider;
        this.errorCode = errorCode;
    }

    public String getProvider() {
        return provider;
    }

    public String getErrorCode() {
        return errorCode;
    }
}
