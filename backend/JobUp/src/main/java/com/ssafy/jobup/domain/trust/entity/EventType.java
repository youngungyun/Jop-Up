package com.ssafy.jobup.domain.trust.entity;

public enum EventType {
    NO_SHOW(5),
    LATE_CANCEL(3);

    private final int points;

    EventType(int points) {
        this.points = points;
    }

    public int getPoints() {
        return points;
    }
}
