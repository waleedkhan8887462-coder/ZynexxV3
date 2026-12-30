#ifndef ZYNEXX_CONFIG_H
#define ZYNEXX_CONFIG_H

struct ZynexxConfig {
    bool silentAim, autoFire, coverHack, aimKill, teleport;
    bool enemyEsp, line, box, health, nickname, distance, skeleton,
         nearbyCount, locationEsp, wallHack;
    bool musicEnabled, soundEffects, customTrack;
    float aimFov, aimSpeed, skeletonThickness, musicVolume, sfxVolume;
    int aimBone;
};

typedef struct ZynexxConfig ZynexxConfig;
extern ZynexxConfig gCfg;

#endif
