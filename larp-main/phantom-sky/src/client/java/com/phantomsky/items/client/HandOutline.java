package com.phantomsky.items.client;

import net.minecraft.client.MinecraftClient;
import net.minecraft.client.network.ClientPlayerEntity;
import net.minecraft.util.Identifier;

/** Decides whether the white hand-outline post effect should be active. */
public final class HandOutline {
	/** assets/phantom_sky_items/post_effect/hand_outline_white.json: white outline, used for the bare hand. */
	public static final Identifier HAND_EFFECT = Identifier.of("phantom_sky_items", "hand_outline_white");

	private HandOutline() {
	}

	public static boolean isOurs(Identifier id) {
		return HAND_EFFECT.equals(id);
	}

	/**
	 * The effect finds the hand by looking at the depth buffer, which only works while vanilla is
	 * actually drawing the first-person hand. Returns the white effect only when both hands are empty
	 * (bare fists), or null when nothing should be outlined.
	 */
	public static Identifier desiredEffect(MinecraftClient client) {
		ClientPlayerEntity player = client.player;
		if (player == null || client.world == null) {
			return null;
		}
		if (client.getCameraEntity() != player) {
			return null;
		}
		if (!client.options.getPerspective().isFirstPerson() || client.options.hudHidden) {
			return null;
		}
		if (player.isSpectator() || player.isSleeping()) {
			return null;
		}
		if (!player.getMainHandStack().isEmpty() || !player.getOffHandStack().isEmpty()) {
			return null;
		}
		return HAND_EFFECT;
	}
}
