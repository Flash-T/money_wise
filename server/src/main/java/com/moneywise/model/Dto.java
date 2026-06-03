package com.moneywise.model;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

public final class Dto {
    private Dto() {}

    public record RegisterRequest(@NotBlank String username, @NotBlank String password, String nickname) {}
    public record LoginRequest(@NotBlank String username, @NotBlank String password) {}
    public record AuthResponse(String token, UserView user) {}
    public record UserView(Long id, String username, String nickname) {}

    public record ProfileRequest(
            @NotNull BigDecimal monthlyIncome,
            @NotNull BigDecimal fixedExpense,
            @NotNull BigDecimal savingTarget,
            BigDecimal debtAmount,
            String lifeStage,
            String controlLevel,
            String goalName
    ) {}

    public record ProfileView(
            BigDecimal monthlyIncome,
            BigDecimal fixedExpense,
            BigDecimal savingTarget,
            BigDecimal debtAmount,
            String lifeStage,
            String controlLevel,
            String goalName
    ) {}

    public record CategoryRequest(@NotBlank String name, String icon, String color) {}
    public record CategoryView(Long id, String name, String icon, String color, boolean builtin) {}

    public record BillRequest(
            @NotNull @Positive BigDecimal amount,
            String type,
            String categoryName,
            String merchant,
            String payChannel,
            LocalDateTime consumeTime,
            String remark
    ) {}

    public record BillView(
            Long id,
            BigDecimal amount,
            String type,
            Long categoryId,
            String categoryName,
            String merchant,
            String payChannel,
            LocalDateTime consumeTime,
            String remark,
            String aiJudgement,
            String aiReason,
            String regretRisk,
            String rawText
    ) {}

    public record ParseTextRequest(@NotBlank String text) {}
    public record TextImportRequest(@NotBlank String text, String source) {}
    public record ImportResult(Long batchId, int totalCount, BigDecimal totalAmount, List<BillView> bills) {}

    public record ScreenshotResult(List<VisionTransaction> transactions, ImportResult importResult) {}
    public record VisionTransaction(
            BigDecimal amount,
            String merchant,
            String consumeTime,
            String payChannel,
            String type,
            String remark,
            String rawText,
            Double confidence
    ) {}

    public record AiBillAnalysis(String categoryName, String aiJudgement, String aiReason, String regretRisk) {}

    public record PurchaseDecisionRequest(
            @NotBlank String itemName,
            @NotNull @Positive BigDecimal amount,
            String categoryName,
            String needLevel,
            String planUse,
            String buyTime
    ) {}

    public record PurchaseDecisionResponse(String decision, String reason, List<String> alternatives) {}

    public record WishlistRequest(
            @NotBlank String itemName,
            @NotNull @Positive BigDecimal amount,
            String categoryName,
            String needLevel,
            String planUse,
            String buyTime
    ) {}

    public record WishlistView(
            Long id,
            String itemName,
            BigDecimal amount,
            String categoryName,
            String needLevel,
            String planUse,
            String buyTime,
            String decision,
            String reason,
            String status
    ) {}

    public record DashboardView(
            BigDecimal monthlyIncome,
            BigDecimal monthlyExpense,
            BigDecimal freeBudgetLeft,
            BigDecimal dailySuggestion,
            String todayAdvice,
            List<Map<String, Object>> riskyCategories,
            List<BillView> recentBills,
            BigDecimal savingTarget,
            BigDecimal savingProgress
    ) {}

    public record ReportView(String periodKey, Map<String, Object> summary, List<Map<String, Object>> insights) {}
}
