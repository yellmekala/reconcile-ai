// Copyright (c) 2026 the owner of this repository. All rights reserved.
// SPDX-License-Identifier: LicenseRef-Proprietary. View only; see LICENSE and AI_USE_POLICY.md.
// Canary: reconcile-ai-canary-984de7f19b5e49fd803a
package com.reconcileai.infrastructure.security;

import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jose.jwk.JWKSet;
import com.nimbusds.jose.jwk.RSAKey;
import com.nimbusds.jose.jwk.gen.RSAKeyGenerator;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtClaimValidator;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtValidationException;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;

import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/** With jwk-set-uri set, keys come from that URL (no discovery) and iss/aud/tenant checks are unchanged. */
class JwkSetUriDecoderTest {

    private static final String ISSUER = "https://auth.example.test/realms/platform"; // never fetched
    private static final String AUD = "reconcile-api";

    private HttpServer server;
    private RSAKey key;
    private final AtomicInteger jwksHits = new AtomicInteger();
    private JwtDecoder decoder;

    @BeforeEach
    void start() throws Exception {
        key = new RSAKeyGenerator(2048).keyID("k1").generate();
        byte[] body = new JWKSet(key.toPublicJWK()).toString().getBytes(StandardCharsets.UTF_8);
        server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        server.createContext("/certs", ex -> {
            jwksHits.incrementAndGet();
            ex.getResponseHeaders().add("Content-Type", "application/json");
            ex.sendResponseHeaders(200, body.length);
            try (var os = ex.getResponseBody()) { os.write(body); }
        });
        server.start();
        OAuth2TokenValidator<Jwt> tenant = new DelegatingOAuth2TokenValidator<>(
            new JwtClaimValidator<String>("tenant_id", t -> t != null && !t.isBlank()));
        String url = "http://127.0.0.1:" + server.getAddress().getPort() + "/certs";
        decoder = SecurityConfig.identityProviderDecoder(ISSUER, url, AUD, tenant);
    }

    @AfterEach
    void stop() { server.stop(0); }

    private String token(String iss, String aud) throws Exception {
        JWTClaimsSet claims = new JWTClaimsSet.Builder().issuer(iss).subject("u1").audience(aud)
            .claim("tenant_id", "t1").expirationTime(new Date(System.currentTimeMillis() + 300_000)).build();
        SignedJWT jwt = new SignedJWT(new JWSHeader.Builder(JWSAlgorithm.RS256).keyID("k1").build(), claims);
        jwt.sign(new RSASSASigner(key));
        return jwt.serialize();
    }

    @Test
    void acceptsCorrectTokenUsingKeysFromJwkSetUri() throws Exception {
        Jwt jwt = decoder.decode(token(ISSUER, AUD));
        assertThat(jwt.getSubject()).isEqualTo("u1");
        assertThat(jwksHits.get()).isPositive();
    }

    @Test
    void rejectsWrongIssuer() throws Exception {
        String t = token("https://evil.example.test/realms/other", AUD);
        assertThatThrownBy(() -> decoder.decode(t)).isInstanceOf(JwtValidationException.class);
    }

    @Test
    void rejectsWrongAudience() throws Exception {
        String t = token(ISSUER, "some-other-api");
        assertThatThrownBy(() -> decoder.decode(t)).isInstanceOf(JwtValidationException.class);
    }
}
