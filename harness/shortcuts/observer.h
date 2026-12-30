#import <Foundation/Foundation.h>

// How many times the stand-in was asked since the count was last reset.
extern NSInteger SGHarnessPosts;
extern NSString *SGHarnessLastAction;
// The card's posts still to be left unanswered, and the actions answered, one after the other.
extern NSInteger SGHarnessCardWaits;
extern NSString *SGHarnessCardDone;
// The stand-in does not say what to tell the listener while it leaves a post unanswered (1).
extern NSInteger SGHarnessSilent;
// Registers the stand-in, which leaves the first `waitPosts` posts unanswered and never answers previous.
void SGHarnessObserve(NSInteger waitPosts);
