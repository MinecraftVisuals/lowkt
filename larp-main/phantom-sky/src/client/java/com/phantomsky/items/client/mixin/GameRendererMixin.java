package com.phantomsky.items.client.mixin;

import com.phantomsky.items.client.HandOutline;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.render.GameRenderer;
import net.minecraft.client.render.RenderTickCounter;
import net.minecraft.util.Identifier;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.Shadow;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

/**
 * Switches the hand-outline post effect on and off at the start of every frame.
 * It never replaces another post effect (for example the creeper view while spectating).
 */
@Mixin(GameRenderer.class)
public abstract class GameRendererMixin {
	// setPostProcessor is private in GameRenderer, so it has to be shadowed to be callable.
	@Shadow
	protected abstract void setPostProcessor(Identifier id);

	@Inject(method = "render", at = @At("HEAD"))
	private void phantomskyitems$updateHandOutline(RenderTickCounter tickCounter, boolean tick, CallbackInfo ci) {
		GameRenderer self = (GameRenderer) (Object) this;
		Identifier current = self.getPostProcessorId();

		Identifier desired = HandOutline.desiredEffect(MinecraftClient.getInstance());

		if (desired != null) {
			// Only start, or switch between our own two effects; never replace another post effect.
			if (current == null || (HandOutline.isOurs(current) && !desired.equals(current))) {
				this.setPostProcessor(desired);
			}
		} else if (HandOutline.isOurs(current)) {
			self.clearPostProcessor();
		}
	}
}
