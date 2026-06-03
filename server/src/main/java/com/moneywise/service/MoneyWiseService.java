package com.moneywise.service;

import com.moneywise.common.ApiException;
import com.moneywise.model.Dto;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.sql.PreparedStatement;
import java.sql.Statement;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.temporal.WeekFields;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

@Service
public class MoneyWiseService {
    private static final Pattern MONEY_PATTERN = Pattern.compile("([^，,。\\s]+)?\\s*(\\d+(?:\\.\\d{1,2})?)\\s*(?:元|块)?");

    private final JdbcTemplate jdbc;
    private final PasswordEncoder passwordEncoder;
    private final AiService aiService;

    public MoneyWiseService(JdbcTemplate jdbc, PasswordEncoder passwordEncoder, AiService aiService) {
        this.jdbc = jdbc;
        this.passwordEncoder = passwordEncoder;
        this.aiService = aiService;
    }

    @Transactional
    public Dto.UserView register(Dto.RegisterRequest request) {
        try {
            Long id = insertAndReturnKey(
                    "INSERT INTO app_user (username, password_hash, nickname) VALUES (?, ?, ?)",
                    request.username(),
                    passwordEncoder.encode(request.password()),
                    StringUtils.hasText(request.nickname()) ? request.nickname() : request.username()
            );
            jdbc.update("INSERT INTO user_finance_profile (user_id) VALUES (?)", id);
            return userById(id);
        } catch (DuplicateKeyException ex) {
            throw new ApiException(HttpStatus.CONFLICT, "Username already exists");
        }
    }

    public Dto.UserView loginUser(String username, String password) {
        Map<String, Object> row = jdbc.queryForMap("SELECT * FROM app_user WHERE username = ?", username);
        if (!passwordEncoder.matches(password, row.get("password_hash").toString())) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "Invalid username or password");
        }
        return new Dto.UserView(((Number) row.get("id")).longValue(), row.get("username").toString(), row.get("nickname").toString());
    }

    public Dto.UserView userById(long id) {
        return jdbc.queryForObject("SELECT id, username, nickname FROM app_user WHERE id = ?", userMapper(), id);
    }

    public Dto.ProfileView profile(long userId) {
        return jdbc.queryForObject("SELECT * FROM user_finance_profile WHERE user_id = ?", profileMapper(), userId);
    }

    public Dto.ProfileView saveProfile(long userId, Dto.ProfileRequest request) {
        jdbc.update("""
                        UPDATE user_finance_profile
                        SET monthly_income=?, fixed_expense=?, saving_target=?, debt_amount=?, life_stage=?, control_level=?, goal_name=?
                        WHERE user_id=?
                        """,
                request.monthlyIncome(), request.fixedExpense(), request.savingTarget(),
                request.debtAmount() == null ? BigDecimal.ZERO : request.debtAmount(),
                defaultString(request.lifeStage(), "NEW_WORKER"),
                defaultString(request.controlLevel(), "NORMAL"),
                request.goalName(),
                userId);
        return profile(userId);
    }

    public List<Dto.CategoryView> categories(long userId) {
        return jdbc.query("SELECT * FROM category WHERE user_id IS NULL OR user_id = ? ORDER BY builtin DESC, id", categoryMapper(), userId);
    }

    public Dto.CategoryView createCategory(long userId, Dto.CategoryRequest request) {
        Long id = insertAndReturnKey(
                "INSERT INTO category (user_id, name, icon, color, builtin) VALUES (?, ?, ?, ?, FALSE)",
                userId,
                request.name(),
                defaultString(request.icon(), "circle"),
                defaultString(request.color(), "#3B82F6")
        );
        return jdbc.queryForObject("SELECT * FROM category WHERE id = ?", categoryMapper(), id);
    }

    public Dto.CategoryView updateCategory(long userId, long id, Dto.CategoryRequest request) {
        int updated = jdbc.update("UPDATE category SET name=?, icon=?, color=? WHERE id=? AND user_id=?",
                request.name(), defaultString(request.icon(), "circle"), defaultString(request.color(), "#3B82F6"), id, userId);
        if (updated == 0) {
            throw new ApiException(HttpStatus.NOT_FOUND, "Category not found or builtin");
        }
        return jdbc.queryForObject("SELECT * FROM category WHERE id = ?", categoryMapper(), id);
    }

    public void deleteCategory(long userId, long id) {
        jdbc.update("DELETE FROM category WHERE id=? AND user_id=?", id, userId);
    }

    public List<Dto.BillView> bills(long userId) {
        return jdbc.query("SELECT * FROM bill_record WHERE user_id=? ORDER BY consume_time DESC, id DESC", billMapper(), userId);
    }

    public Dto.BillView bill(long userId, long id) {
        return jdbc.query("SELECT * FROM bill_record WHERE user_id=? AND id=?", billMapper(), userId, id)
                .stream().findFirst().orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Bill not found"));
    }

    @Transactional
    public Dto.BillView createBill(long userId, Dto.BillRequest request) {
        Dto.BillRequest normalized = normalizeBill(request);
        Dto.AiBillAnalysis analysis = aiService.analyzeBill(normalized, profile(userId), recentBills(userId, 20));
        Long categoryId = ensureCategory(userId, analysis.categoryName());
        Long id = insertAndReturnKey("""
                        INSERT INTO bill_record
                        (user_id, amount, type, category_id, category_name, merchant, pay_channel, consume_time, remark, ai_judgement, ai_reason, regret_risk, raw_text)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                userId, normalized.amount(), defaultString(normalized.type(), "EXPENSE"), categoryId, analysis.categoryName(),
                defaultString(normalized.merchant(), analysis.categoryName()), normalized.payChannel(),
                Timestamp.valueOf(normalized.consumeTime()), normalized.remark(), analysis.aiJudgement(), analysis.aiReason(), analysis.regretRisk(), normalized.remark());
        createAdvice(userId, id, "BILL", "消费判断", analysis.aiReason());
        return bill(userId, id);
    }

    public Dto.BillView updateBill(long userId, long id, Dto.BillRequest request) {
        Dto.BillRequest normalized = normalizeBill(request);
        Long categoryId = ensureCategory(userId, defaultString(normalized.categoryName(), aiService.guessCategory(normalized.merchant())));
        int updated = jdbc.update("""
                        UPDATE bill_record SET amount=?, type=?, category_id=?, category_name=?, merchant=?, pay_channel=?, consume_time=?, remark=?
                        WHERE user_id=? AND id=?
                        """,
                normalized.amount(), defaultString(normalized.type(), "EXPENSE"), categoryId, normalized.categoryName(), normalized.merchant(),
                normalized.payChannel(), Timestamp.valueOf(normalized.consumeTime()), normalized.remark(), userId, id);
        if (updated == 0) {
            throw new ApiException(HttpStatus.NOT_FOUND, "Bill not found");
        }
        return bill(userId, id);
    }

    public void deleteBill(long userId, long id) {
        jdbc.update("DELETE FROM bill_record WHERE user_id=? AND id=?", userId, id);
    }

    @Transactional
    public Dto.ImportResult importText(long userId, String text, String source) {
        List<Dto.BillRequest> parsed = parseBills(text);
        List<Dto.BillView> saved = new ArrayList<>();
        BigDecimal total = BigDecimal.ZERO;
        for (Dto.BillRequest request : parsed) {
            Dto.BillView bill = createBill(userId, request);
            saved.add(bill);
            total = total.add(bill.amount());
        }
        Long batchId = insertAndReturnKey("INSERT INTO import_batch (user_id, source, total_amount, total_count, raw_text) VALUES (?, ?, ?, ?, ?)",
                userId, defaultString(source, "TEXT"), total, saved.size(), text);
        return new Dto.ImportResult(batchId, saved.size(), total, saved);
    }

    @Transactional
    public Dto.ScreenshotResult importScreenshot(long userId, byte[] bytes) {
        List<Dto.VisionTransaction> transactions = aiService.extractTransactions(bytes);
        StringBuilder text = new StringBuilder();
        for (Dto.VisionTransaction tx : transactions) {
            text.append(defaultString(tx.merchant(), "未知商户")).append(' ')
                    .append(tx.amount() == null ? BigDecimal.ZERO : tx.amount()).append(' ')
                    .append(defaultString(tx.consumeTime(), "")).append(' ')
                    .append(defaultString(tx.payChannel(), "")).append('\n');
        }
        Dto.ImportResult result = importText(userId, text.toString(), "SCREENSHOT");
        return new Dto.ScreenshotResult(transactions, result);
    }

    public List<Dto.BillRequest> parseBills(String text) {
        List<Dto.BillRequest> bills = new ArrayList<>();
        Matcher matcher = MONEY_PATTERN.matcher(text);
        while (matcher.find()) {
            BigDecimal amount = new BigDecimal(matcher.group(2));
            String merchant = cleanMerchant(matcher.group(1));
            if (!StringUtils.hasText(merchant)) {
                merchant = "手动记录";
            }
            String category = aiService.guessCategory(merchant + " " + text);
            bills.add(new Dto.BillRequest(amount, "EXPENSE", category, merchant, null, LocalDateTime.now(), text));
        }
        if (bills.isEmpty()) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "No bill amount found in text");
        }
        return bills;
    }

    public Dto.DashboardView dashboard(long userId) {
        Dto.ProfileView profile = profile(userId);
        YearMonth month = YearMonth.now();
        LocalDateTime start = month.atDay(1).atStartOfDay();
        LocalDateTime end = month.plusMonths(1).atDay(1).atStartOfDay();
        BigDecimal expense = queryMoney("SELECT COALESCE(SUM(amount),0) FROM bill_record WHERE user_id=? AND type='EXPENSE' AND consume_time>=? AND consume_time<?", userId, start, end);
        BigDecimal income = profile.monthlyIncome();
        BigDecimal freeLeft = income.subtract(profile.fixedExpense()).subtract(profile.savingTarget()).subtract(expense);
        int daysLeft = Math.max(1, month.lengthOfMonth() - LocalDate.now().getDayOfMonth() + 1);
        BigDecimal daily = freeLeft.max(BigDecimal.ZERO).divide(BigDecimal.valueOf(daysLeft), 2, java.math.RoundingMode.HALF_UP);
        List<Map<String, Object>> risky = categoryStats(userId, start, end);
        String advice = risky.isEmpty()
                ? "今天保持理性消费，优先确认每笔支出的真实必要性。"
                : "建议今天重点控制 " + risky.getFirst().get("categoryName") + "，避免高频小额消费继续累积。";
        BigDecimal savingProgress = income.subtract(expense).max(BigDecimal.ZERO);
        return new Dto.DashboardView(income, expense, freeLeft, daily, advice, risky, recentBills(userId, 5), profile.savingTarget(), savingProgress);
    }

    public Dto.ReportView report(long userId, String type) {
        YearMonth month = YearMonth.now();
        String periodKey = type.equalsIgnoreCase("weekly")
                ? LocalDate.now().getYear() + "-W" + LocalDate.now().get(WeekFields.of(Locale.CHINA).weekOfWeekBasedYear())
                : month.toString();
        return aiService.buildReport(periodKey, dashboard(userId), categoryStats(userId, month.atDay(1).atStartOfDay(), month.plusMonths(1).atDay(1).atStartOfDay()));
    }

    public Dto.PurchaseDecisionResponse purchaseDecision(long userId, Dto.PurchaseDecisionRequest request) {
        return aiService.decidePurchase(request, profile(userId), dashboard(userId));
    }

    @Transactional
    public Dto.WishlistView addWishlist(long userId, Dto.WishlistRequest request) {
        Dto.PurchaseDecisionResponse decision = purchaseDecision(userId, new Dto.PurchaseDecisionRequest(
                request.itemName(), request.amount(), request.categoryName(), request.needLevel(), request.planUse(), request.buyTime()));
        Long id = insertAndReturnKey("""
                        INSERT INTO wish_list (user_id, item_name, amount, category_name, need_level, plan_use, buy_time, decision, reason)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """,
                userId, request.itemName(), request.amount(), request.categoryName(), defaultString(request.needLevel(), "NOT_NEEDED"),
                request.planUse(), request.buyTime(), decision.decision(), decision.reason());
        return wishlistItem(userId, id);
    }

    public List<Dto.WishlistView> wishlist(long userId) {
        return jdbc.query("SELECT * FROM wish_list WHERE user_id=? ORDER BY created_at DESC", wishlistMapper(), userId);
    }

    public Dto.WishlistView updateWishlist(long userId, long id, Dto.WishlistRequest request) {
        int updated = jdbc.update("""
                        UPDATE wish_list SET item_name=?, amount=?, category_name=?, need_level=?, plan_use=?, buy_time=?
                        WHERE user_id=? AND id=?
                        """,
                request.itemName(), request.amount(), request.categoryName(), defaultString(request.needLevel(), "NOT_NEEDED"),
                request.planUse(), request.buyTime(), userId, id);
        if (updated == 0) {
            throw new ApiException(HttpStatus.NOT_FOUND, "Wishlist item not found");
        }
        return wishlistItem(userId, id);
    }

    public void deleteWishlist(long userId, long id) {
        jdbc.update("DELETE FROM wish_list WHERE user_id=? AND id=?", userId, id);
    }

    private Dto.WishlistView wishlistItem(long userId, long id) {
        return jdbc.query("SELECT * FROM wish_list WHERE user_id=? AND id=?", wishlistMapper(), userId, id)
                .stream().findFirst().orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Wishlist item not found"));
    }

    private void createAdvice(long userId, Long billId, String type, String title, String content) {
        jdbc.update("INSERT INTO ai_advice (user_id, bill_id, advice_type, title, content) VALUES (?, ?, ?, ?, ?)",
                userId, billId, type, title, content);
    }

    private List<Dto.BillView> recentBills(long userId, int limit) {
        return jdbc.query("SELECT * FROM bill_record WHERE user_id=? ORDER BY consume_time DESC, id DESC LIMIT ?", billMapper(), userId, limit);
    }

    private List<Map<String, Object>> categoryStats(long userId, LocalDateTime start, LocalDateTime end) {
        return jdbc.queryForList("""
                SELECT category_name AS categoryName, SUM(amount) AS amount, COUNT(*) AS count
                FROM bill_record
                WHERE user_id=? AND type='EXPENSE' AND consume_time>=? AND consume_time<?
                GROUP BY category_name
                ORDER BY amount DESC
                LIMIT 5
                """, userId, start, end);
    }

    private BigDecimal queryMoney(String sql, Object... args) {
        BigDecimal value = jdbc.queryForObject(sql, BigDecimal.class, args);
        return value == null ? BigDecimal.ZERO : value;
    }

    private Long ensureCategory(long userId, String name) {
        List<Long> ids = jdbc.query("SELECT id FROM category WHERE (user_id IS NULL OR user_id=?) AND name=? ORDER BY builtin DESC LIMIT 1",
                (rs, rowNum) -> rs.getLong(1), userId, name);
        if (!ids.isEmpty()) {
            return ids.getFirst();
        }
        return insertAndReturnKey("INSERT INTO category (user_id, name, icon, color) VALUES (?, ?, ?, ?)", userId, name, "circle", "#3B82F6");
    }

    private Dto.BillRequest normalizeBill(Dto.BillRequest request) {
        return new Dto.BillRequest(
                request.amount(),
                defaultString(request.type(), "EXPENSE"),
                request.categoryName(),
                defaultString(request.merchant(), defaultString(request.categoryName(), "手动记录")),
                request.payChannel(),
                request.consumeTime() == null ? LocalDateTime.now() : request.consumeTime(),
                request.remark()
        );
    }

    private Long insertAndReturnKey(String sql, Object... args) {
        KeyHolder holder = new GeneratedKeyHolder();
        jdbc.update(connection -> {
            PreparedStatement ps = connection.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
            for (int i = 0; i < args.length; i++) {
                ps.setObject(i + 1, args[i]);
            }
            return ps;
        }, holder);
        Number key = holder.getKeyList().isEmpty()
                ? null
                : (Number) holder.getKeyList().getFirst().get("id");
        if (key == null) {
            throw new ApiException(HttpStatus.INTERNAL_SERVER_ERROR, "Insert did not return id");
        }
        return key.longValue();
    }

    private String defaultString(String value, String fallback) {
        return StringUtils.hasText(value) ? value : fallback;
    }

    private String cleanMerchant(String value) {
        if (value == null) {
            return "";
        }
        return value.replaceAll("今天|昨日|昨天|花了|买|坐|吃|，|,|。", "").trim();
    }

    private RowMapper<Dto.UserView> userMapper() {
        return (rs, rowNum) -> new Dto.UserView(rs.getLong("id"), rs.getString("username"), rs.getString("nickname"));
    }

    private RowMapper<Dto.ProfileView> profileMapper() {
        return (rs, rowNum) -> new Dto.ProfileView(
                rs.getBigDecimal("monthly_income"),
                rs.getBigDecimal("fixed_expense"),
                rs.getBigDecimal("saving_target"),
                rs.getBigDecimal("debt_amount"),
                rs.getString("life_stage"),
                rs.getString("control_level"),
                rs.getString("goal_name")
        );
    }

    private RowMapper<Dto.CategoryView> categoryMapper() {
        return (rs, rowNum) -> new Dto.CategoryView(rs.getLong("id"), rs.getString("name"), rs.getString("icon"), rs.getString("color"), rs.getBoolean("builtin"));
    }

    private RowMapper<Dto.BillView> billMapper() {
        return (rs, rowNum) -> new Dto.BillView(
                rs.getLong("id"),
                rs.getBigDecimal("amount"),
                rs.getString("type"),
                rs.getObject("category_id") == null ? null : rs.getLong("category_id"),
                rs.getString("category_name"),
                rs.getString("merchant"),
                rs.getString("pay_channel"),
                rs.getTimestamp("consume_time").toLocalDateTime(),
                rs.getString("remark"),
                rs.getString("ai_judgement"),
                rs.getString("ai_reason"),
                rs.getString("regret_risk"),
                rs.getString("raw_text")
        );
    }

    private RowMapper<Dto.WishlistView> wishlistMapper() {
        return (rs, rowNum) -> new Dto.WishlistView(
                rs.getLong("id"),
                rs.getString("item_name"),
                rs.getBigDecimal("amount"),
                rs.getString("category_name"),
                rs.getString("need_level"),
                rs.getString("plan_use"),
                rs.getString("buy_time"),
                rs.getString("decision"),
                rs.getString("reason"),
                rs.getString("status")
        );
    }
}
