// Copyright (c) 2026 the owner of this repository. All rights reserved.
// SPDX-License-Identifier: LicenseRef-Proprietary. View only; see LICENSE and AI_USE_POLICY.md.
package com.reconcileai.api;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

/**
 * Deep-link fallback for the Angular console that is packaged into the image under classpath:/static.
 * A browser refresh on a client-side route must return index.html, not 404. Only the UI's own routes are listed, so
 * nothing here can shadow /api, /actuator, /mcp, /v3/api-docs, /swagger-ui or /dev. Keep in sync with ui/src/app/app.routes.ts.
 */
@Controller
public class SpaFallbackController {

    @GetMapping({"/login", "/auth/callback", "/breaks", "/breaks/{id}", "/approvals", "/audit"})
    public String index() {
        return "forward:/index.html";
    }
}
