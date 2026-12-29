// Where the main thread is while the covers are swiped: another thread stops it every millisecond for an instant, walks its
// stack, and the end says how many of the busy samples each function was in (itself or something it called). The Mac's own
// `sample` found a simulator app at rest here while it was not (2026-12-29).
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <mach/mach.h>
#import <pthread.h>
#import <stdatomic.h>

enum { kDepth = 160, kMost = 16000 };
static uintptr_t (*stacks)[kDepth];
static int *depths, taken;
static atomic_bool running;
static mach_port_t mainThread;
static uintptr_t low, high;

static int walk(uintptr_t *frames) {
    int n = 0;
    if (thread_suspend(mainThread) != KERN_SUCCESS) return 0;
#if __x86_64__
    x86_thread_state64_t state;
    mach_msg_type_number_t count = x86_THREAD_STATE64_COUNT;
    kern_return_t got = thread_get_state(mainThread, x86_THREAD_STATE64, (thread_state_t)&state, &count);
    uintptr_t pc = state.__rip, fp = state.__rbp;
#else
    arm_thread_state64_t state;
    mach_msg_type_number_t count = ARM_THREAD_STATE64_COUNT;
    kern_return_t got = thread_get_state(mainThread, ARM_THREAD_STATE64, (thread_state_t)&state, &count);
    uintptr_t pc = arm_thread_state64_get_pc(state), fp = arm_thread_state64_get_fp(state);
#endif
    if (got == KERN_SUCCESS) {
        frames[n++] = pc;
        while (n < kDepth && fp >= low && fp + 16 <= high && !(fp & 7)) {
            uintptr_t next = ((uintptr_t *)fp)[0], back = ((uintptr_t *)fp)[1];
            if (back) frames[n++] = back;
            if (next <= fp) break;
            fp = next;
        }
    }
    thread_resume(mainThread);
    return n;
}

static void *sampling(void *unused) {
    while (atomic_load(&running) && taken < kMost) {
        depths[taken] = walk(stacks[taken]);
        taken++;
        usleep(1000);
    }
    return NULL;
}

static pthread_t sampler;
void HarnessProfileStart(void) {
    mainThread = mach_thread_self();
    high = (uintptr_t)pthread_get_stackaddr_np(pthread_self());
    low = high - pthread_get_stacksize_np(pthread_self());
    stacks = calloc(kMost, sizeof(*stacks));
    depths = calloc(kMost, sizeof(int));
    atomic_store(&running, true);
    pthread_create(&sampler, NULL, sampling, NULL);
}

void HarnessProfileEnd(void) {
    atomic_store(&running, false);
    pthread_join(sampler, NULL);
    NSCountedSet<NSString *> *within = [NSCountedSet set];
    NSMutableDictionary<NSNumber *, NSString *> *names = [NSMutableDictionary dictionary];
    int busy = 0;
    for (int i = 0; i < taken; i++) {
        NSMutableSet<NSString *> *here = [NSMutableSet set];
        for (int j = 0; j < depths[i]; j++) {
            NSNumber *at = @(stacks[i][j]);
            NSString *name = names[at];
            if (!name) {
                Dl_info info;
                name = dladdr((void *)stacks[i][j], &info) && info.dli_sname ? @(info.dli_sname) : @"?";
                names[at] = name;
            }
            [here addObject:name];
            // At rest in the run loop.
            if (j < 4 && [name hasPrefix:@"mach_msg"] && depths[i] < 16) {
                here = nil;
                break;
            }
        }
        if (!here) continue;
        busy++;
        for (NSString *name in here) [within addObject:name];
    }
    NSLog(@"[profile] %d samples, %d busy", taken, busy);
    NSArray<NSString *> *all = [within.allObjects sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) { return [@([within countForObject:b]) compare:@([within countForObject:a])]; }];
    for (NSString *name in [all subarrayWithRange:NSMakeRange(0, MIN(all.count, 260))]) NSLog(@"[profile] %5lu %@", (unsigned long)[within countForObject:name], name);
}
