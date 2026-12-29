# Business Questions

## Main topic: Does money win rounds?

In CS2 teams buy weapons and armor at the start of every round with the money they earned.
I want to find out how much the money spent decides who wins the round.

I chose this topic because the round data is the biggest part of my dataset,
so the results are more reliable.

1. **How often does the team with the more expensive equipment win the round?**
   To see if spending more money usually means winning.

2. **Does a bigger money difference mean a higher chance to win?**
   I group the rounds by the difference in equipment value (for example 0–5k, 5–10k, 10k+)
   to see if a small difference matters, or only a big one.

3. **What is the win rate for each buy type?**
   HLTV marks every buy as pistols only, force buy or full buy (rifles + armor).
   I want to compare how strong each buy is against the others, for example force buy vs full buy.

4. **How often do eco rounds win, and which teams won the most?**
   An eco round is a round where a team buys only pistols to save money (not counting the pistol rounds 1 and 13).
   To see how often the poor team still wins.

5. **Does the team that wins the pistol round also win the next rounds?**
   I check rounds 2 and 3 (and 14 and 15 in the second half),
   to see how much one pistol round decides the start of a half.

6. **Is there a difference between CT and T side?**
   Win rate per side, overall and per map, to see if some maps are easier for one side.

## Other questions about the tournament

7. **Who were the best players?**
   Ranked by rating and ADR, only players with at least 5 maps.

8. **What share of their matches did each team win?**
   Matches won divided by matches played, for each team (over all 3 stages).

9. **Which maps were picked and banned the most?**
   From the map veto data.

10. **How much prize money did each team win?**
    Total over all three stages.

## Limits

- The data is from one tournament only (107 matches, 208 maps, 4,511 rounds).
  The results describe this tournament, not CS2 in general.
- Overtime rounds (148) have no equipment value on HLTV, so questions 1–5 use only regulation rounds.
- For player statistics I use only the rows with side = 'Both', otherwise every value is counted 3 times.
