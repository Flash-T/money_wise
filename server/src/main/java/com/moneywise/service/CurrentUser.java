package com.moneywise.service;

import com.moneywise.common.ApiException;
import com.moneywise.security.JwtService;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.context.SecurityContextHolder;

public final class CurrentUser {
    private CurrentUser() {}

    public static long id() {
        Object principal = SecurityContextHolder.getContext().getAuthentication() == null
                ? null
                : SecurityContextHolder.getContext().getAuthentication().getPrincipal();
        if (principal instanceof JwtService.AuthUser user) {
            return user.id();
        }
        throw new ApiException(HttpStatus.UNAUTHORIZED, "Login required");
    }
}
