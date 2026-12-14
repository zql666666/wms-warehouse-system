package com.example.wms_module.config;

import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * 全局跨域配置。
 *
 * 目的：让 thread_control.html 即使通过 WorkBuddy 预览服务器（不同端口/源）
 * 或 file:// 直接打开，也能调用本服务的 /thread/** 接口。
 * 若页面由本服务同源（http://localhost:9090）托管，则等同同源，无影响。
 */
@Configuration
public class CorsConfig implements WebMvcConfigurer {

    @Override
    public void addCorsMappings(CorsRegistry registry) {
        registry.addMapping("/thread/**")
                .allowedOriginPatterns("*")
                .allowedMethods("GET", "POST", "OPTIONS")
                .allowedHeaders("*")
                .allowCredentials(true);
    }
}
