// simples. renderizando um cubo com ilusao de otica e conectando linhas 
#import <Cocoa/Cocoa.h>
#include <cmath>

const int windowWidth = 600;
const int windowHeight = 600;

float rotationAngle = 0.0f;

// 3D vector
struct Vector3 {
    float x;
    float y;
    float z;
};

// 2D vector
struct Vector2 {
    float x;
    float y;
};

// cube vertices in 3D space
Vector3 cubeVertices[] = {
    {-1,-1,-1},{ 1,-1,-1},{ 1, 1,-1},{-1, 1,-1},
    {-1,-1, 1},{ 1,-1, 1},{ 1, 1, 1},{-1, 1, 1}
};

// edges connecting vertices
int cubeEdges[][2] = {
    {0,1},{1,2},{2,3},{3,0},
    {4,5},{5,6},{6,7},{7,4},
    {0,4},{1,5},{2,6},{3,7}
};

// rotate a point around Y axis
Vector3 rotateAroundY(Vector3 point) {
    float sine = sin(rotationAngle);
    float cosine = cos(rotationAngle);

    return {
        point.x * cosine - point.z * sine,
        point.y,
        point.x * sine + point.z * cosine
    };
}

// perspective projection (3D → 2D)
Vector2 projectPerspective(Vector3 point) {
    float cameraDistance = 3.0f;

    return {
        windowWidth  / 2.0f + point.x / (point.z + cameraDistance) * 200.0f,
        windowHeight / 2.0f + point.y / (point.z + cameraDistance) * 200.0f
    };
}

@interface RenderView : NSView {
    uint32_t* framebuffer;
}
@end

@implementation RenderView

- (id)init {
    self = [super initWithFrame:NSMakeRect(0,0,windowWidth,windowHeight)];
    framebuffer = new uint32_t[windowWidth * windowHeight];

    // render loop (~60 FPS)
    [NSTimer scheduledTimerWithTimeInterval:1.0/60.0
                                     target:self
                                   selector:@selector(updateFrame)
                                   userInfo:nil
                                    repeats:YES];
    return self;
}

// update game / engine state
- (void)updateFrame {
    rotationAngle += 0.02f;
    [self setNeedsDisplay:YES];
}

// render frame
- (void)drawRect:(NSRect)rect {
    memset(framebuffer, 0, windowWidth * windowHeight * 4);

    Vector2 projectedPoints[8];

    for (int i = 0; i < 8; i++) {
        Vector3 rotatedVertex = rotateAroundY(cubeVertices[i]);
        projectedPoints[i] = projectPerspective(rotatedVertex);
    }

    // draw cube edges
    for (auto& edge : cubeEdges) {
        Vector2 start = projectedPoints[edge[0]];
        Vector2 end   = projectedPoints[edge[1]];

        for (float t = 0; t < 1.0f; t += 0.002f) {
            int pixelX = start.x + (end.x - start.x) * t;
            int pixelY = start.y + (end.y - start.y) * t;

            if (pixelX >= 0 && pixelY >= 0 &&
                pixelX < windowWidth && pixelY < windowHeight) {
                framebuffer[pixelY * windowWidth + pixelX] = 0xFFFFFFFF;
            }
        }
    }

    CGContextRef context = [[NSGraphicsContext currentContext] CGContext];
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();

    CGDataProviderRef dataProvider =
        CGDataProviderCreateWithData(NULL, framebuffer,
                                     windowWidth * windowHeight * 4, NULL);

    CGImageRef image = CGImageCreate(
        windowWidth, windowHeight,
        8, 32, windowWidth * 4,
        colorSpace,
        kCGImageAlphaNoneSkipLast,
        dataProvider,
        NULL, false,
        kCGRenderingIntentDefault
    );

    CGContextDrawImage(context,
        CGRectMake(0,0,windowWidth,windowHeight), image);

    CGImageRelease(image);
    CGDataProviderRelease(dataProvider);
    CGColorSpaceRelease(colorSpace);
}
@end

int main() {
    [NSApplication sharedApplication];

    NSWindow* window = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(0,0,windowWidth,windowHeight)
        styleMask:NSWindowStyleMaskTitled
        backing:NSBackingStoreBuffered
        defer:NO];

    [window setContentView:[RenderView new]];
    [window makeKeyAndOrderFront:nil];

    [NSApp run];
}
