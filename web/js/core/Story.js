// Port of Sources/Core/Story.swift. Generated from it by hand-run script; keep the text identical.
export const Speaker = Object.freeze({ pom: 'Pom', nutmeg: 'Nan Nutmeg', drift: 'Old Drift', star: 'The Star', santa: 'Santa' });
const L = (who, text, cue = null) => ({ who, text, cue });
const C = (theme, music, underTree, santa, lines) => ({ theme, music, underTree, santa, lines });
export function cutscene(theme, music, lines, { underTree = false, santa = false } = {}) { return C(theme, music, underTree, santa, lines); }
export const line = L;

export const Story = {
  scenes: {
  'w0-1': C('village', 'map', false, false, [
      L('Nan Nutmeg', 'Pom! There you are. Tomorrow is Christmas Eve, and you\'ve got a whole mountain of presents to deliver.'),
      L('Pom', 'I know, Nan Nutmeg! I can\'t wait! There\'s just one little problem…'),
      L('Nan Nutmeg', 'Oh dear. What is it?'),
      L('Pom', 'I was only built this morning. I don\'t know how to do ANYTHING.'),
      L('Nan Nutmeg', 'Ha! Then it\'s a good thing I run the Snowman School. Every snowman on Jingle Peak has learned from me.'),
      L('Nan Nutmeg', 'I\'ll be waiting along the way. Whenever you reach me, I\'ll show you something new, and then you can try it.'),
      L('Pom', 'Running, jumping, all of it?'),
      L('Nan Nutmeg', 'All of it, dear. Hat on, scarf tight. Class begins!'),
    ]),
    'w1-1': C('village', 'map', false, false, [
      L('Nan Nutmeg', 'There you are, Pom! It\'s Christmas Eve, and every present is wrapped and ready.'),
      L('Pom', 'Then I\'m off, Nan Nutmeg! When the last one reaches the great tree on the summit, Christmas begins!'),
      L('Old Drift', 'Christmas, Christmas, CHRISTMAS! Every year, the same jolly racket!', 'driftArrives'),
      L('Nan Nutmeg', 'Old Drift! The storm cloud from the top of the mountain!'),
      L('Old Drift', 'No star. No singing. This year, all you\'re getting is SNOW!', 'starGoesOut'),
      L('Pom', 'The treetop star! He\'s blown it right out!', 'driftLeaves'),
      L('Nan Nutmeg', 'And his blizzard has buried every road. No sleigh will get through that.'),
      L('Pom', 'Then I\'ll go on foot, one chimney at a time. I\'m a snowman. What\'s a little snow?'),
      L('Nan Nutmeg', 'Open the glowing gifts along the way. There\'s old magic in them, and you\'ll need it.'),
      L('Pom', 'Nan… why is he so cross with Christmas?'),
      L('Nan Nutmeg', 'Do you know, dear, I don\'t think anybody has ever asked him.'),
      L('Pom', 'Then I\'ll ask him myself. Hold on, everyone. Christmas is on its way up!'),
    ]),
    'w1-4': C('treetop', 'map', false, false, [
      L('Pom', 'The great tree! I made it. Every chimney done, and just one present left…'),
      L('Old Drift', 'YOU! I blew, I froze, I buried you in snow, and you STILL came all the way up here?', 'driftArrives'),
      L('Pom', 'I had presents to deliver. And a question. Old Drift, why do you hate Christmas?'),
      L('Old Drift', '…Every year I float over your roofs and look in at the windows.', 'driftSulks'),
      L('Old Drift', 'Everybody is laughing. Everybody has a present with their name on it. Everybody but me.'),
      L('Pom', 'Nobody has ever given you one? Not even once?'),
      L('Old Drift', 'I DON\'T WANT TO TALK ABOUT IT! If I can\'t have Christmas, then NOBODY can!', 'driftStorms'),
      L('Pom', 'He\'s too upset to listen. I\'ll have to calm that storm down first.'),
      L('Pom', 'And then… I know exactly who this last present is for.', 'present'),
    ]),
    'w2-1': C('village', 'map', true, false, [
      L('Nan Nutmeg', 'My word. It goes right up through the clouds!'),
      L('Pom', 'It\'s bigger than the whole mountain. Which way do I go, Nan?'),
      L('Nan Nutmeg', 'Up, dear. Always up. There\'s a great big bulb at the end of every stage. Light it, and that part of the tree wakes up again.'),
      L('Old Drift', 'Wait, wait! One more thing! If you find any Sticky Mittens, put them on. You can cling to walls with those!', 'driftVisits'),
      L('Pom', 'How do you know there are mittens up there?'),
      L('Old Drift', '…I may have blown a whole box of them into the branches last winter. Sorry.'),
      L('Pom', 'Ha! Then I\'ll put them to good use. Here I go!'),
    ]),
    'w2-7': C('crooked', 'map', false, false, [
      L('Pom', 'The top of the tree! Hello? Star? It\'s me, Pom. I\'ve come to help.'),
      L('The Star', 'Go away. Don\'t look at me. I\'m all crooked.'),
      L('Pom', 'You\'re hurt. There\'s a crack right through you.'),
      L('The Star', 'It\'s dark in here. I was meant to be the brightest thing on the mountain, and now I make everything GLOOMY!'),
      L('Pom', 'All those bulbs up here have gone out. No wonder it feels dark.'),
      L('The Star', 'Stay back! The gloom just comes pouring out of me, and I can\'t stop it!', 'driftStorms'),
      L('Pom', 'Then I won\'t fight you. I\'ll light every bulb on these branches, until you remember how to shine.'),
    ]),
    'w3-1': C('frozenSea', 'map', false, false, [
      L('Nan Nutmeg', 'The end of the land, Pom. From here on the sea is frozen, more or less.'),
      L('Pom', 'More or less?'),
      L('Nan Nutmeg', 'The floes hold you for a moment, then down they go. Keep hopping and you\'ll stay dry.'),
      L('Old Drift', 'Pom! Wait! I\'ve brought you something from the old present store. Boots! With bells on!', 'driftVisits'),
      L('Old Drift', 'Jingle Boots. Jump, then stomp, and frozen ice just smashes. Ask me how I know.'),
      L('Pom', 'How do you know?'),
      L('Old Drift', '…The roof of my cloud house is a bit lower than it used to be.'),
      L('Pom', 'Ha! Thank you, Drift. North it is. Santa, here I come!'),
    ]),
    'w3-8': C('santa', 'map', false, true, [
      L('Pom', 'Santa\'s workshop… and there he is! Santa! It\'s me, Pom, from Jingle Peak!'),
      L('Santa', 'Pom? Never heard of him. The workshop is CLOSED. Christmas is CANCELLED.', 'santaGloomy'),
      L('Pom', 'Santa, your eyes have gone all grey. That\'s the gloom from the star! It got into you.'),
      L('Santa', 'Gloom? Nonsense. I\'ve simply realised that presents are a lot of fuss and bother.'),
      L('Santa', 'In fact, here, have some. They\'re FULL of fuss and bother!'),
      L('Pom', 'They\'re full of gloom! If I whip them back, every one will knock a little gloom out of him.'),
      L('Pom', 'Hold on, Santa. I\'m giving you back every single one!'),
    ]),
  },
  arrivals: {
  'w2': C('village', 'map', false, false, [
      L('Nan Nutmeg', 'What a Christmas, Pom! And just look at that star. It\'s shining brighter than ever.'),
      L('Old Drift', 'Pom! Nan! Come quick! It\'s the star! I didn\'t do it this time, I PROMISE!', 'driftVisits'),
      L('Pom', 'Old Drift? Slow down. What\'s the matter?'),
      L('Old Drift', 'When I blew it out, I must have cracked it. And now something dark has crept in through the crack…', 'starTurns'),
      L('Nan Nutmeg', 'Gloom. Oh, that poor star. It\'s all crooked.'),
      L('Pom', 'Nan, the tree! It\'s GROWING!', 'treeGrows'),
      L('Old Drift', 'I tried to fly up and help, but that light blows clouds away like dandelion fluff.'),
      L('Nan Nutmeg', 'Then somebody will have to climb it. Branch by branch, from the very bottom to the very top.'),
      L('Pom', 'I\'m good at climbing! And I\'ve got a spare scarf.'),
      L('Old Drift', 'You\'d do that? For something I broke?'),
      L('Pom', 'That\'s what friends are for. Keep the cocoa warm!'),
    ]),
    'w3': C('village', 'map', false, false, [
      L('Nan Nutmeg', 'Look at that star, Pom. Straight and bright, and the whole tree is twinkling.'),
      L('Pom', 'Nan, look! Something dark just shot out of the star… and it\'s blowing away north!', 'gloomFliesNorth'),
      L('Old Drift', 'I saw it too! A big gloomy wisp, going faster than any wind I know.', 'driftVisits'),
      L('Pom', 'North? What\'s up north?'),
      L('Nan Nutmeg', 'Why, the North Pole. And look, a letter\'s just come. From the Pole itself!', 'letter'),
      L('Nan Nutmeg', '“No more Christmas. The workshop is closed. Signed, S.” Oh my. That\'s Santa\'s own handwriting.'),
      L('Pom', 'The gloom! It\'s got into SANTA!'),
      L('Old Drift', 'The North Pole is miles away. Across the frozen sea, the tundra, under the lights in the sky…'),
      L('Nan Nutmeg', 'There\'s an old mail plane at the edge of the tundra. If you can reach it, it\'ll fly you the rest of the way.'),
      L('Pom', 'Then I\'m going north. Nobody cancels Christmas, not even Santa. Especially not Santa!'),
    ]),
  },
  santaQuest: C('santa', 'map', false, true, [
      L('Santa', 'Pom. Thank you. I feel like myself again, ho ho! And the workshop is open for Christmas!', 'santaFreed'),
      L('Pom', 'You\'re welcome, Santa. You gave us all quite a fright.'),
      L('Santa', 'One more thing, my young friend. Up and down the mountain, the tree and the road north, there are golden ornaments.'),
      L('Santa', '66 of them. Find every last one, and bring them all to me here at the workshop.', 'ornaments'),
      L('Pom', 'All 66? What for?'),
      L('Santa', 'Ah, that\'s a surprise. But I promise you this: it will be a very good reward, and well worth it.'),
      L('Pom', 'Then I\'ll find every one. See you soon, Santa!'),
    ]),
  handOver: C('santa', 'map', false, true, [
      L('Santa', 'Well I never. Sixty-six golden ornaments, every one of them! Ho ho ho!', 'ornaments'),
      L('Pom', 'I promised I\'d bring them all. So… what\'s the surprise?'),
      L('Santa', 'Two surprises! First: Maker World. My workshop is yours. Build levels of your very own, then share them.'),
      L('Santa', 'And second: the Admin Panel, my own control desk. Jump to any level, any moment. It\'s on the title screen.'),
      L('Pom', 'My own levels! Thank you, Santa!'),
      L('Santa', 'Thank YOU, Pom. Merry Christmas!'),
    ]),
};

export const Credits = { lines: ['Pom\'s Jingle Peak', '', 'Made by mm-mckenzie', 'Made with Claude', '', 'Starring', 'Pom, the snowman', 'Nan Nutmeg, of the Snowman School', 'Old Drift, the storm cloud', 'The Star, on top of the Great Tree', 'Santa, at the North Pole', '', 'Every picture, tune and jingle made in code', '', 'Thank you for playing!', 'Merry Christmas'] };

const count = s => [...s].length;
/** Types the lines out one at a time and waits for the player after each. */
export class StoryPlayer {
  static lettersPerSecond = 42.0;
  constructor(story) { this.story = story; this.index = 0; this.done = story.lines.length === 0; this.typed = 0; }
  get line() { return this.story.lines[this.index]; }
  get shown() { return Math.min(count(this.line.text), Math.trunc(this.typed)); }
  get lineFinished() { return this.shown === count(this.line.text); }
  tick(dt) { this.typed += dt * StoryPlayer.lettersPerSecond; }
  confirm() {
    if (this.done) return;
    if (!this.lineFinished) this.typed = count(this.line.text);
    else if (this.index + 1 < this.story.lines.length) { this.index += 1; this.typed = 0; }
    else this.done = true;
  }
  skip() { this.done = true; }
}
