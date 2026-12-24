// Déclarations du framework privé MultitouchSupport (non documenté par Apple).
#pragma once
#include <CoreFoundation/CoreFoundation.h>
typedef struct { float x, y; } MTPoint;
typedef struct { MTPoint position, velocity; } MTVector;
typedef struct {
    int32_t frame;
    double timestamp;
    int32_t identifier;
    int32_t state;            // 3 = se pose, 4 = en contact, 5 = se lève
    int32_t fingerID, handID;
    MTVector normalized;      // 0…1, origine en bas à gauche
    float size;
    int32_t unknown1;
    float angle, majorAxis, minorAxis;
    MTVector absolute;
    int32_t unknown2, unknown3;
    float density;
} MTTouch;
_Static_assert(sizeof(MTTouch) == 96, "MTTouch layout");
typedef void *MTDeviceRef;
typedef int (*MTContactCallback)(MTDeviceRef, MTTouch *, int32_t, double, int32_t);
CFArrayRef MTDeviceCreateList(void) CF_RETURNS_RETAINED;
void MTRegisterContactFrameCallback(MTDeviceRef, MTContactCallback);
void MTUnregisterContactFrameCallback(MTDeviceRef, MTContactCallback);
int32_t MTDeviceStart(MTDeviceRef, int32_t);
int32_t MTDeviceStop(MTDeviceRef);
int32_t MTDeviceGetSensorSurfaceDimensions(MTDeviceRef, int32_t *w, int32_t *h); // 1/100 mm
