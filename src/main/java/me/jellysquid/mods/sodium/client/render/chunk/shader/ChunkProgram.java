package me.jellysquid.mods.sodium.client.render.chunk.shader;

import me.jellysquid.mods.sodium.client.gl.shader.GlProgram;
import me.jellysquid.mods.sodium.client.gl.device.RenderDevice;
import me.jellysquid.mods.sodium.client.render.GameRendererContext;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.util.math.MatrixStack;
import net.minecraft.util.math.Vec3d;
import net.minecraft.util.Identifier;
import org.lwjgl.opengl.GL20C;
import org.lwjgl.system.MemoryStack;

import com.mojang.blaze3d.platform.GlStateManager;

import java.util.function.Function;

/**
 * A forward-rendering shader program for chunks.
 */
public class ChunkProgram extends GlProgram {
    // Uniform variable binding indexes
    private final int uModelViewProjectionMatrix;
    private final int uModelScale;
    private final int uTextureScale;
    private final int uBlockTex;
    private final int uLightTex;
    private final int uWind;

    // The fog shader component used by this program in order to setup the appropriate GL state
    private final ChunkShaderFogComponent fogShader;

    protected ChunkProgram(RenderDevice owner, Identifier name, int handle, Function<ChunkProgram, ChunkShaderFogComponent> fogShaderFunction) {
        super(owner, name, handle);

        this.uModelViewProjectionMatrix = this.getUniformLocation("u_ModelViewProjectionMatrix");

        this.uBlockTex = this.getUniformLocation("u_BlockTex");
        this.uLightTex = this.getUniformLocation("u_LightTex");
        this.uModelScale = this.getUniformLocation("u_ModelScale");
        this.uTextureScale = this.getUniformLocation("u_TextureScale");
        this.uWind = this.getUniformLocation("u_Wind");

        this.fogShader = fogShaderFunction.apply(this);
    }

    private static float wrap(double value) {
        double period = 40.0 * Math.PI;
        return (float) (((value % period) + period) % period);
    }

    public void setup(MatrixStack matrixStack, float modelScale, float textureScale) {
        GlStateManager.uniform1(this.uBlockTex, 0);
        GlStateManager.uniform1(this.uLightTex, 2);

        GL20C.glUniform3f(this.uModelScale, modelScale, modelScale, modelScale);
        GL20C.glUniform2f(this.uTextureScale, textureScale, textureScale);

        // SoftWind: all wave frequencies are multiples of 0.05, so 40 * PI wraps without a jump
        Vec3d camera = MinecraftClient.getInstance().gameRenderer.getCamera().getPos();
        GL20C.glUniform4f(this.uWind, wrap(camera.x), wrap(camera.y), wrap(camera.z),
                wrap(System.nanoTime() / 1.0e9));

        this.fogShader.setup();

        try (MemoryStack memoryStack = MemoryStack.stackPush()) {
        	GlStateManager.uniformMatrix4(this.uModelViewProjectionMatrix, false,
                    GameRendererContext.getModelViewProjectionMatrix(matrixStack.peek(), memoryStack));
        }
    }
}
