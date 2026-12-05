// Copyright (c) 2026 the owner of this repository. All rights reserved.
// SPDX-License-Identifier: LicenseRef-Proprietary. View only; see LICENSE and AI_USE_POLICY.md.
package com.reconcileai.security;

import com.reconcileai.support.AbstractPostgresIT;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.forwardedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * The console is served same-origin from classpath:/static. Static files are not on the test classpath (they are added
 * only by the Docker build), so this asserts the routing and security decisions: UI routes are anonymous and forward to
 * index.html, while API, MCP and other paths keep requiring a JWT.
 */
@ActiveProfiles({"test", "mock-llm"})
@AutoConfigureMockMvc
class SpaServingIT extends AbstractPostgresIT {

    @Autowired
    MockMvc mvc;

    @Test
    void deepLinksForwardToIndexWithoutAuthentication() throws Exception {
        for (String route : new String[] {"/login", "/auth/callback", "/breaks", "/breaks/123", "/approvals", "/audit"}) {
            mvc.perform(get(route)).andExpect(status().isOk()).andExpect(forwardedUrl("/index.html"));
        }
    }

    @Test
    void staticShellIsNotBehindAuthentication() throws Exception {
        // No file on the test classpath: anonymous access gets past security and reaches the resource handler (404),
        // never a 401.
        mvc.perform(get("/index.html")).andExpect(status().isNotFound());
        mvc.perform(get("/main-ABC123.js")).andExpect(status().isNotFound());
    }

    @Test
    void apiAndOtherPathsStillRequireAuthentication() throws Exception {
        for (String path : new String[] {"/api/v1/breaks", "/api/v1/audit/verify", "/mcp", "/actuator/env", "/some/unknown/path"}) {
            mvc.perform(get(path)).andExpect(status().isUnauthorized());
        }
    }

    @Test
    void healthAndAuthConfigStayPublic() throws Exception {
        mvc.perform(get("/actuator/health")).andExpect(status().isOk());
        mvc.perform(get("/api/v1/auth/config")).andExpect(status().isOk());
    }
}
