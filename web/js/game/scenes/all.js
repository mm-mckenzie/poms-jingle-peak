// Every screen registers itself in Scenes (so the router needs no import of each one).
import { Scenes } from './registry.js';
import { LevelScene } from './LevelScene.js';
import { TitleScene } from './TitleScene.js';
import { MapScene } from './MapScene.js';
import { CutsceneScene } from './CutsceneScene.js';
import { ResultsScene, EndingScene, CreditsScene, SantaListScene } from './StoryScenes.js';
import { HubScene, AdminPanelScene } from './HubAdmin.js';
import { MakerMapScene, MakerScene } from './MakerScenes.js';
import { MakerLevel } from '../../core/Maker.js';
Object.assign(Scenes, {
  Level: LevelScene, Title: TitleScene, Map: MapScene, Cutscene: CutsceneScene, Results: ResultsScene, Ending: EndingScene,
  Credits: CreditsScene, SantaList: SantaListScene, Hub: HubScene, AdminPanel: AdminPanelScene, MakerMap: MakerMapScene, Maker: MakerScene,
  MakerLevel,
});
