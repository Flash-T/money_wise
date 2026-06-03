package com.moneywise.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.moneywise.common.ApiException;
import com.moneywise.config.MoneyWiseProperties;
import com.moneywise.model.Dto;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Service;
import org.springframework.util.StringUtils;
import org.springframework.web.client.RestClient;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class AiService {
    private static final ObjectMapper MAPPER = new ObjectMapper().findAndRegisterModules();

    private final MoneyWiseProperties properties;
    private final RestClient.Builder restClientBuilder;

    public AiService(MoneyWiseProperties properties, RestClient.Builder restClientBuilder) {
        this.properties = properties;
        this.restClientBuilder = restClientBuilder;
    }

    public Dto.AiBillAnalysis analyzeBill(Dto.BillRequest bill, Dto.ProfileView profile, List<Dto.BillView> recentBills) {
        if (!StringUtils.hasText(properties.getDeepseek().getApiKey())) {
            return ruleBasedAnalysis(bill, recentBills);
        }
        String prompt = """
                你是“该花吗”AI 消费决策助手。请根据用户画像、最近消费和当前账单判断消费分类、是否该花、后悔风险。
                只返回 JSON：{"categoryName":"餐饮","aiJudgement":"OK_SPEND","aiReason":"...","regretRisk":"LOW"}。
                aiJudgement 只能是 MUST_SPEND, OK_SPEND, SPEND_LESS, NOT_RECOMMENDED, DELAY。
                regretRisk 只能是 LOW, MEDIUM, HIGH。
                """;
        Map<String, Object> payload = Map.of(
                "model", properties.getDeepseek().getModel(),
                "messages", List.of(
                        Map.of("role", "system", "content", prompt),
                        Map.of("role", "user", "content", Map.of("bill", bill, "profile", profile, "recentBills", recentBills).toString())
                ),
                "temperature", 0.2,
                "response_format", Map.of("type", "json_object")
        );
        try {
            JsonNode root = deepseek().post()
                    .uri("/chat/completions")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(payload)
                    .retrieve()
                    .body(JsonNode.class);
            String content = root.at("/choices/0/message/content").asText();
            return MAPPER.readValue(content, Dto.AiBillAnalysis.class);
        } catch (Exception ex) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "DeepSeek analysis failed: " + ex.getMessage());
        }
    }

    public Dto.PurchaseDecisionResponse decidePurchase(Dto.PurchaseDecisionRequest request, Dto.ProfileView profile, Dto.DashboardView dashboard) {
        if (!StringUtils.hasText(properties.getDeepseek().getApiKey())) {
            String decision = request.amount().compareTo(dashboard.freeBudgetLeft()) > 0 ? "DELAY" : "OK_SPEND";
            String reason = decision.equals("DELAY")
                    ? "本月自由预算不足，建议放入冷静清单，等下次收入到账后再决定。"
                    : "当前预算可以覆盖这笔支出，但仍建议确认它是否属于真实需要。";
            return new Dto.PurchaseDecisionResponse(decision, reason, List.of("等待 24 小时", "寻找平替", "考虑二手"));
        }
        String prompt = """
                你是“该花吗”AI 消费决策助手。判断用户想买的东西是否该买。
                只返回 JSON：{"decision":"DELAY","reason":"...","alternatives":["..."]}。
                decision 只能是 OK_SPEND, SPEND_LESS, NOT_RECOMMENDED, DELAY。
                """;
        Map<String, Object> payload = Map.of(
                "model", properties.getDeepseek().getModel(),
                "messages", List.of(
                        Map.of("role", "system", "content", prompt),
                        Map.of("role", "user", "content", Map.of("item", request, "profile", profile, "dashboard", dashboard).toString())
                ),
                "temperature", 0.2,
                "response_format", Map.of("type", "json_object")
        );
        try {
            JsonNode root = deepseek().post()
                    .uri("/chat/completions")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(payload)
                    .retrieve()
                    .body(JsonNode.class);
            return MAPPER.readValue(root.at("/choices/0/message/content").asText(), Dto.PurchaseDecisionResponse.class);
        } catch (Exception ex) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "DeepSeek purchase decision failed: " + ex.getMessage());
        }
    }

    public List<Dto.VisionTransaction> extractTransactions(byte[] imageBytes) {
        String prompt = """
                你是账单截图识别器，只抽取图片中的交易记录，不做消费建议。
                返回严格 JSON 数组，每项字段：
                amount 数字, merchant 商户, consumeTime 时间文本, payChannel 支付渠道, type EXPENSE/INCOME/REFUND/TRANSFER,
                remark 备注, rawText 原始识别文本, confidence 0-1。
                没有交易时返回 []。
                """;
        Map<String, Object> request = new LinkedHashMap<>();
        request.put("model", properties.getOllama().getQwenVlModel());
        request.put("stream", false);
        request.put("messages", List.of(Map.of(
                "role", "user",
                "content", prompt,
                "images", List.of(Base64.getEncoder().encodeToString(imageBytes))
        )));
        try {
            JsonNode root = ollama().post()
                    .uri("/api/chat")
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(request)
                    .retrieve()
                    .body(JsonNode.class);
            String content = root.at("/message/content").asText("[]");
            return MAPPER.readValue(jsonOnly(content), new TypeReference<>() {});
        } catch (Exception ex) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Ollama Qwen2.5-VL screenshot extraction failed: " + ex.getMessage());
        }
    }

    public Dto.ReportView buildReport(String periodKey, Dto.DashboardView dashboard, List<Map<String, Object>> categoryStats) {
        Map<String, Object> summary = new LinkedHashMap<>();
        summary.put("monthlyIncome", dashboard.monthlyIncome());
        summary.put("monthlyExpense", dashboard.monthlyExpense());
        summary.put("freeBudgetLeft", dashboard.freeBudgetLeft());
        summary.put("savingProgress", dashboard.savingProgress());
        summary.put("todayAdvice", dashboard.todayAdvice());
        List<Map<String, Object>> insights = List.of(
                Map.of("title", "本月最大问题", "content", dashboard.riskyCategories().isEmpty() ? "暂无明显高风险类别" : dashboard.riskyCategories().getFirst().get("categoryName") + " 支出偏高"),
                Map.of("title", "AI 建议", "content", "优先控制高频小额消费，把每日可花金额稳定在 " + dashboard.dailySuggestion() + " 元以内"),
                Map.of("title", "下月预算", "content", "根据当前支出结构，建议为外卖、奶茶和娱乐设置单独上限")
        );
        return new Dto.ReportView(periodKey, summary, insights);
    }

    private Dto.AiBillAnalysis ruleBasedAnalysis(Dto.BillRequest bill, List<Dto.BillView> recentBills) {
        String text = ((bill.categoryName() == null ? "" : bill.categoryName()) + " " + (bill.merchant() == null ? "" : bill.merchant()) + " " + (bill.remark() == null ? "" : bill.remark())).toLowerCase();
        String category = guessCategory(text);
        long sameCategoryCount = recentBills.stream().filter(item -> category.equals(item.categoryName())).count();
        String judgement = "OK_SPEND";
        String risk = "LOW";
        String reason = "这笔消费在当前预算下看起来可以接受。";
        if (List.of("奶茶", "外卖", "娱乐").contains(category) && sameCategoryCount >= 3) {
            judgement = "SPEND_LESS";
            risk = "HIGH";
            reason = "最近同类消费频率较高，建议减少频次，避免形成冲动消费。";
        }
        if (bill.amount().compareTo(new BigDecimal("300")) > 0 && !List.of("住房", "交通").contains(category)) {
            judgement = "DELAY";
            risk = "MEDIUM";
            reason = "金额较高，建议加入冷静清单或等下次收入到账后再决定。";
        }
        return new Dto.AiBillAnalysis(category, judgement, reason, risk);
    }

    public String guessCategory(String text) {
        if (text.contains("奶茶") || text.contains("咖啡")) return "奶茶";
        if (text.contains("外卖") || text.contains("美团") || text.contains("饿了么")) return "外卖";
        if (text.contains("地铁") || text.contains("公交") || text.contains("打车")) return "交通";
        if (text.contains("游戏") || text.contains("电影")) return "娱乐";
        if (text.contains("房租") || text.contains("物业")) return "住房";
        if (text.contains("工资") || text.contains("收入")) return "收入";
        if (text.contains("购物") || text.contains("淘宝") || text.contains("京东")) return "购物";
        return "餐饮";
    }

    public LocalDateTime parseTimeOrNow(String value) {
        if (!StringUtils.hasText(value)) {
            return LocalDateTime.now();
        }
        try {
            return LocalDateTime.parse(value.replace(" ", "T"));
        } catch (Exception ignored) {
            return LocalDateTime.now();
        }
    }

    private RestClient deepseek() {
        return restClientBuilder.baseUrl(properties.getDeepseek().getBaseUrl())
                .defaultHeader("Authorization", "Bearer " + properties.getDeepseek().getApiKey())
                .build();
    }

    private RestClient ollama() {
        return restClientBuilder.baseUrl(properties.getOllama().getBaseUrl()).build();
    }

    private String jsonOnly(String content) {
        int arrayStart = content.indexOf('[');
        int arrayEnd = content.lastIndexOf(']');
        if (arrayStart >= 0 && arrayEnd > arrayStart) {
            return content.substring(arrayStart, arrayEnd + 1);
        }
        int objectStart = content.indexOf('{');
        int objectEnd = content.lastIndexOf('}');
        if (objectStart >= 0 && objectEnd > objectStart) {
            return "[" + content.substring(objectStart, objectEnd + 1) + "]";
        }
        return "[]";
    }
}
