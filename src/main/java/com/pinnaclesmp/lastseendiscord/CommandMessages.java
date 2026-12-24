package com.pinnaclesmp.lastseendiscord;

import net.kyori.adventure.text.Component;

import static net.kyori.adventure.text.Component.text;
import static net.kyori.adventure.text.format.NamedTextColor.GRAY;
import static net.kyori.adventure.text.format.NamedTextColor.GREEN;
import static net.kyori.adventure.text.format.NamedTextColor.RED;
import static net.kyori.adventure.text.format.NamedTextColor.WHITE;
import static net.kyori.adventure.text.format.NamedTextColor.YELLOW;

/** Builds command replies as literal text; dynamic values are never parsed as markup. */
final class CommandMessages {
    private CommandMessages() {
    }

    static Component statusField(String label, String value) {
        return text(label + ": ", YELLOW).append(text(value, WHITE));
    }

    static Component statusPair(String firstLabel, String firstValue, String secondLabel, String secondValue) {
        return statusField(firstLabel, firstValue)
                .append(text(" ", WHITE))
                .append(text("| ", GRAY))
                .append(statusField(secondLabel, secondValue));
    }

    static Component helpEntry(String label, String syntax, String description) {
        return text("/" + label + " " + syntax + " ", YELLOW)
                .append(text("- " + description, GRAY));
    }

    static Component webhookTestResult(boolean success, String message) {
        return text(message, success ? GREEN : RED);
    }
}
