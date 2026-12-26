# 英语玩法统一结算页接入清单（EN-T-400，Refs #5784）

2026-12-25 逐页核对 apps/english/lib/ui：以下页面的过关页已走共通 SettlementPanel（经 EnglishSettlement 或直接使用）。

choose_page、crossword_page、dialogue_branch_page、dialogue_page、dialogue_play_page、dictation_page、exam_hall_page、first_outpost_page、fish_food_page、fragment_word_page、frog_pond_game_page、gate_page、guess_game_page、guess_sort_page、level_page、listen_choose_page、listen_place_page、match_clear_page、match_game_page、passage_page、read_along_page、read_along_score_page、recognize_page、remediation_page、review_hub_page、ruin_page、ruin_puzzle_page、sentence_blocks_page、sentence_tap_page、shop_page、shop_stall_page、sort_box_page、spell_spot_page、transform_page、treasure_page、triple_clear_page、word_drag_page、word_uno_page；每日学习完成页（daily_session_page）用乐乐与星级收尾（PR #6686）。

## 不接入（无过关页，不打分）

- cover_word_page：遮词自测，不计时、不打分。
- diagnostic_page：前哨战，不打分，结果为分档报告页。
- story_player_page、learn_cards_page、concept_animation_*：讲解/故事，无成绩。
