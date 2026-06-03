package com.moneywise.model;

public final class Enums {
    private Enums() {}

    public enum BillType { INCOME, EXPENSE, TRANSFER, REFUND }
    public enum Judgement { MUST_SPEND, OK_SPEND, SPEND_LESS, NOT_RECOMMENDED, DELAY }
    public enum RegretRisk { LOW, MEDIUM, HIGH }
    public enum ControlLevel { STRICT, NORMAL, OBSERVE }
    public enum LifeStage { STUDENT, NEW_WORKER, FREELANCER, SHARED_RENT, COUPLE }
    public enum WishStatus { COOLING, BOUGHT, GIVEN_UP }
}
