package com.moneywise.controller;

import com.moneywise.model.Dto;
import com.moneywise.security.JwtService;
import com.moneywise.service.CurrentUser;
import com.moneywise.service.MoneyWiseService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api")
public class AuthController {
    private final MoneyWiseService service;
    private final JwtService jwtService;

    public AuthController(MoneyWiseService service, JwtService jwtService) {
        this.service = service;
        this.jwtService = jwtService;
    }

    @PostMapping("/auth/register")
    public Dto.AuthResponse register(@Valid @RequestBody Dto.RegisterRequest request) {
        Dto.UserView user = service.register(request);
        return new Dto.AuthResponse(jwtService.issue(user.id(), user.username()), user);
    }

    @PostMapping("/auth/login")
    public Dto.AuthResponse login(@Valid @RequestBody Dto.LoginRequest request) {
        Dto.UserView user = service.loginUser(request.username(), request.password());
        return new Dto.AuthResponse(jwtService.issue(user.id(), user.username()), user);
    }

    @GetMapping("/me")
    public Dto.UserView me() {
        return service.userById(CurrentUser.id());
    }
}
