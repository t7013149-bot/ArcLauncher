// Path helpers: rootless uses ROOT_PATH_NS, roothide resolves jbroot dynamically.
#pragma once
#import <Foundation/Foundation.h>

#if __has_include(<roothide.h>)
#include <roothide.h>
#define AL_JB(p) jbroot(p)
#else
#include <rootless.h>
#define AL_JB(p) ROOT_PATH_NS(p)
#endif
