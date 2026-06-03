package com.moneywise;

import com.moneywise.model.Dto;
import com.moneywise.service.MoneyWiseService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

import java.math.BigDecimal;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest
class MoneyWiseApplicationTests {
    @Autowired
    MoneyWiseService service;

    @Test
    void registerProfileBillDashboardAndWishlist() {
        Dto.UserView user = service.register(new Dto.RegisterRequest("alice", "password123", "Alice"));

        service.saveProfile(user.id(), new Dto.ProfileRequest(
                new BigDecimal("5800"),
                new BigDecimal("1800"),
                new BigDecimal("1000"),
                BigDecimal.ZERO,
                "NEW_WORKER",
                "NORMAL",
                "存旅行基金"
        ));

        Dto.BillView bill = service.createBill(user.id(), new Dto.BillRequest(
                new BigDecimal("18"),
                "EXPENSE",
                "奶茶",
                "奶茶",
                "WECHAT",
                null,
                "今天奶茶 18"
        ));

        assertThat(bill.id()).isNotNull();
        assertThat(service.dashboard(user.id()).monthlyExpense()).isEqualByComparingTo("18");

        Dto.WishlistView wish = service.addWishlist(user.id(), new Dto.WishlistRequest(
                "蓝牙耳机",
                new BigDecimal("499"),
                "数码配件",
                "NOT_NEEDED",
                "日常娱乐",
                "本周内"
        ));

        assertThat(wish.decision()).isNotBlank();
    }

    @Test
    void parseNaturalLanguageBills() {
        assertThat(service.parseBills("今天吃饭 28，奶茶 14，地铁 4")).hasSize(3);
    }
}
