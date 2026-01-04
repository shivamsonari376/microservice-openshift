package com.example.order;

import org.springframework.web.bind.annotation.*;
import java.util.*;

@RestController
@RequestMapping("/api")
public class OrderServiceController {

    @GetMapping("/health")
    public Map<String, Object> health() {
        return Map.of("service", "order-service", "status", "UP");
    }

    @GetMapping("/hello")
    public Map<String, Object> hello(@RequestParam(defaultValue = "world") String name) {
        return Map.of("message", "Hello, " + name + " from order-service!");
    }
}