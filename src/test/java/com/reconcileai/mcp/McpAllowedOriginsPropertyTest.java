// Copyright (c) 2026 the owner of this repository. All rights reserved.
// SPDX-License-Identifier: LicenseRef-Proprietary. View only; see LICENSE and AI_USE_POLICY.md.
package com.reconcileai.mcp;

import com.reconcileai.infrastructure.mcp.McpProperties;
import org.junit.jupiter.api.Test;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;

import static org.assertj.core.api.Assertions.assertThat;

/** CORS_ALLOWED_ORIGINS feeds reconcile.mcp.allowed-origins as a comma-separated list of exact origins. */
class McpAllowedOriginsPropertyTest {

    @EnableConfigurationProperties(McpProperties.class)
    static class Cfg { }

    private final ApplicationContextRunner runner = new ApplicationContextRunner().withUserConfiguration(Cfg.class);

    @Test
    void commaSeparatedValueIsHonoured() {
        runner.withPropertyValues("reconcile.mcp.allowed-origins=https://reconcile.attestlab.pro, http://localhost:5173")
            .run(ctx -> assertThat(ctx.getBean(McpProperties.class).allowedOrigins())
                .containsExactly("https://reconcile.attestlab.pro", "http://localhost:5173"));
    }

    @Test
    void emptyValueMeansNoOrigins() {
        runner.withPropertyValues("reconcile.mcp.allowed-origins=")
            .run(ctx -> assertThat(ctx.getBean(McpProperties.class).allowedOrigins()).isEmpty());
    }

    @Test
    void wildcardIsRejected() {
        runner.withPropertyValues("reconcile.mcp.allowed-origins=*")
            .run(ctx -> assertThat(ctx).hasFailed());
    }
}
