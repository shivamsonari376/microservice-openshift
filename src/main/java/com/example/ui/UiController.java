
package com.example.ui;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.client.RestClient;

import java.util.Map;

@Controller
public class UiController {

    private final RestClient restClient;

    // Read from application.properties which uses env vars with defaults
    @Value("${customer.service.url}")
    private String customerServiceUrl;

    @Value("${order.service.url}")
    private String orderServiceUrl;

    public UiController(RestClient restClient) {
        this.restClient = restClient;
    }

    @GetMapping("/")
    public String index(Model model) {
        model.addAttribute("customerHealth", get(customerServiceUrl + "/api/health"));
        model.addAttribute("orderHealth", get(orderServiceUrl + "/api/health"));
        model.addAttribute("greeting", "");
        return "index";
    }

    @GetMapping("/hello")
    public String hello(@RequestParam(defaultValue = "world") String name, Model model) {
        String cust = get(customerServiceUrl + "/api/hello?name=" + name);
        String ord  = get(orderServiceUrl + "/api/hello?name=" + name);

        // Optionally re-check health here
        model.addAttribute("customerHealth", get(customerServiceUrl + "/api/health"));
        model.addAttribute("orderHealth", get(orderServiceUrl + "/api/health"));
        model.addAttribute("greeting", cust + " | " + ord);
        return "index";
    }

    private String get(String url) {
        try {
            Map<?, ?> body = restClient.get()
                                       .uri(url)
                                       .retrieve()
                                       .body(Map.class);
            return body != null ? body.toString() : "EMPTY response from " + url;
        } catch (Exception e) {
            return "ERROR calling " + url + ": " + e.getMessage();
        }
    }
}

