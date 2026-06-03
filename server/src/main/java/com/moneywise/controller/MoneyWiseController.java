package com.moneywise.controller;

import com.moneywise.model.Dto;
import com.moneywise.service.CurrentUser;
import com.moneywise.service.MoneyWiseService;
import jakarta.validation.Valid;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.util.List;

@RestController
@RequestMapping("/api")
public class MoneyWiseController {
    private final MoneyWiseService service;

    public MoneyWiseController(MoneyWiseService service) {
        this.service = service;
    }

    @GetMapping("/profile")
    public Dto.ProfileView profile() {
        return service.profile(CurrentUser.id());
    }

    @PutMapping("/profile")
    public Dto.ProfileView saveProfile(@Valid @RequestBody Dto.ProfileRequest request) {
        return service.saveProfile(CurrentUser.id(), request);
    }

    @GetMapping("/categories")
    public List<Dto.CategoryView> categories() {
        return service.categories(CurrentUser.id());
    }

    @PostMapping("/categories")
    public Dto.CategoryView createCategory(@Valid @RequestBody Dto.CategoryRequest request) {
        return service.createCategory(CurrentUser.id(), request);
    }

    @PutMapping("/categories/{id}")
    public Dto.CategoryView updateCategory(@PathVariable long id, @Valid @RequestBody Dto.CategoryRequest request) {
        return service.updateCategory(CurrentUser.id(), id, request);
    }

    @DeleteMapping("/categories/{id}")
    public void deleteCategory(@PathVariable long id) {
        service.deleteCategory(CurrentUser.id(), id);
    }

    @GetMapping("/bills")
    public List<Dto.BillView> bills() {
        return service.bills(CurrentUser.id());
    }

    @PostMapping("/bills")
    public Dto.BillView createBill(@Valid @RequestBody Dto.BillRequest request) {
        return service.createBill(CurrentUser.id(), request);
    }

    @GetMapping("/bills/{id}")
    public Dto.BillView bill(@PathVariable long id) {
        return service.bill(CurrentUser.id(), id);
    }

    @PutMapping("/bills/{id}")
    public Dto.BillView updateBill(@PathVariable long id, @Valid @RequestBody Dto.BillRequest request) {
        return service.updateBill(CurrentUser.id(), id, request);
    }

    @DeleteMapping("/bills/{id}")
    public void deleteBill(@PathVariable long id) {
        service.deleteBill(CurrentUser.id(), id);
    }

    @PostMapping("/bills/parse-text")
    public List<Dto.BillRequest> parseText(@Valid @RequestBody Dto.ParseTextRequest request) {
        return service.parseBills(request.text());
    }

    @PostMapping("/import/wechat")
    public Dto.ImportResult importWechat(@Valid @RequestBody Dto.TextImportRequest request) {
        return service.importText(CurrentUser.id(), request.text(), "WECHAT");
    }

    @PostMapping("/import/alipay")
    public Dto.ImportResult importAlipay(@Valid @RequestBody Dto.TextImportRequest request) {
        return service.importText(CurrentUser.id(), request.text(), "ALIPAY");
    }

    @PostMapping("/import/file")
    public Dto.ImportResult importFile(@RequestParam(value = "source", defaultValue = "FILE") String source,
                                       @RequestPart("file") MultipartFile file) throws IOException {
        String text = new String(file.getBytes());
        return service.importText(CurrentUser.id(), text, source);
    }

    @PostMapping(value = "/import/screenshot", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public Dto.ScreenshotResult importScreenshot(@RequestPart("file") MultipartFile file) throws IOException {
        return service.importScreenshot(CurrentUser.id(), file.getBytes());
    }

    @PostMapping("/ai/analyze-bill")
    public Dto.BillView analyzeBill(@Valid @RequestBody Dto.BillRequest request) {
        return service.createBill(CurrentUser.id(), request);
    }

    @PostMapping("/ai/purchase-decision")
    public Dto.PurchaseDecisionResponse purchaseDecision(@Valid @RequestBody Dto.PurchaseDecisionRequest request) {
        return service.purchaseDecision(CurrentUser.id(), request);
    }

    @GetMapping("/reports/weekly")
    public Dto.ReportView weeklyReport() {
        return service.report(CurrentUser.id(), "weekly");
    }

    @GetMapping("/reports/monthly")
    public Dto.ReportView monthlyReport() {
        return service.report(CurrentUser.id(), "monthly");
    }

    @GetMapping("/wishlist")
    public List<Dto.WishlistView> wishlist() {
        return service.wishlist(CurrentUser.id());
    }

    @PostMapping("/wishlist")
    public Dto.WishlistView addWishlist(@Valid @RequestBody Dto.WishlistRequest request) {
        return service.addWishlist(CurrentUser.id(), request);
    }

    @PutMapping("/wishlist/{id}")
    public Dto.WishlistView updateWishlist(@PathVariable long id, @Valid @RequestBody Dto.WishlistRequest request) {
        return service.updateWishlist(CurrentUser.id(), id, request);
    }

    @DeleteMapping("/wishlist/{id}")
    public void deleteWishlist(@PathVariable long id) {
        service.deleteWishlist(CurrentUser.id(), id);
    }

    @GetMapping("/dashboard")
    public Dto.DashboardView dashboard() {
        return service.dashboard(CurrentUser.id());
    }
}
