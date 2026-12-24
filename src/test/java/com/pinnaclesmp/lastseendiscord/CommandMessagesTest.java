package com.pinnaclesmp.lastseendiscord;

import net.kyori.adventure.text.Component;
import net.kyori.adventure.text.serializer.legacy.LegacyComponentSerializer;
import org.junit.jupiter.api.Test;

import static net.kyori.adventure.text.format.NamedTextColor.GREEN;
import static net.kyori.adventure.text.format.NamedTextColor.RED;
import static net.kyori.adventure.text.format.NamedTextColor.WHITE;
import static org.junit.jupiter.api.Assertions.assertEquals;

class CommandMessagesTest {
    private static final LegacyComponentSerializer LEGACY = LegacyComponentSerializer.legacySection();

    @Test
    void statusFieldRetainsLabelAndValueColors() {
        assertEquals("§eState: §fIDLE", LEGACY.serialize(CommandMessages.statusField("State", "IDLE")));
    }

    @Test
    void statusPairRetainsBothLabelsValuesAndSeparator() {
        assertEquals("§eWebhook configured: §fyes §7| §eRuntime state: §fusable",
                LEGACY.serialize(CommandMessages.statusPair(
                        "Webhook configured", "yes", "Runtime state", "usable")));
    }

    @Test
    void helpEntryRetainsAliasSyntaxDescriptionAndColors() {
        assertEquals("§e/lsd recover-create confirm §7- Resume message creation.",
                LEGACY.serialize(CommandMessages.helpEntry(
                        "lsd", "recover-create confirm", "Resume message creation.")));
        assertEquals("§e/lastseendiscord status §7- Show status.",
                LEGACY.serialize(CommandMessages.helpEntry("lastseendiscord", "status", "Show status.")));
    }

    @Test
    void dynamicWebhookAndStatusTextIsLiteralNotMarkup() {
        String message = "<click:run_command:'/stop'>Not a command</click> §c";
        assertEquals(Component.text(message, GREEN), CommandMessages.webhookTestResult(true, message));
        assertEquals(Component.text(message, RED), CommandMessages.webhookTestResult(false, message));
        assertEquals(Component.text(message, WHITE),
                CommandMessages.statusField("Last result", message).children().getFirst());
    }
}
