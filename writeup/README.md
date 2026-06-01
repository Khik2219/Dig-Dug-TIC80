# TIC-80 Remake of *Dig Dug* 
### By Macie Mangini and Kaito Hikino

![Screenshot of Remake](screenshot.gif)

# Introduction

Our goal in this project was to recreate the core mechanics of the classic arcade and Atari game *Dig Dug* while adapting them to the constraints of the TIC-80 console. Due to differences in coding languages and even between console versions of *Dig Dug*, we mainly focused on recreating the core gameplay and graphics. This included tunnel digging, player tracking enemies, the harpoon attack, and rock mechanics. Because of TIC-80’s tile-based map and sprite system, a lot of implementation decisions and design choices were influenced by those constraints. In several places, we simplified or modified the mechanics from the original game to ensure consistent gameplay while keeping the code manageable. On top of this, we introduced our own flavor in areas where we felt the game could benefit from visual differences.

# Visual Style and Sprite Design

One of the first steps in recreating *Dig Dug* was deciding whether to visually emulate the Atari or arcade version. As seen in the picture below, we drew inspiration from both, and the choices were often made first by visual appeal and then by the constraints of TIC-80. The original *Dig Dug* sprites were created for arcade hardware with different resolution constraints, so we reinterpreted them as simple pixel sprites that retain the same recognizable shapes and colors. If the sprites were too complex for the 8x8 TIC-80 sprite editor, we would instead reinterpret the Atari sprites.

![Dig Dug Arcade Version](DigDugArcade.jpg)
![Dig Dug Atari Version](DigDugAtari.jpg)

The figure below compares the arcade version of the red monster, Pooka, with the reinterpreted version used in our game. Because our remake replaces the original inflation mechanic with a stun system, the second Pooka sprite is the monster’s stunned state when hit by the harpoon.

![Pooka sprite comparison](PookaComparison.png)

Our version preserves the red body and large eyes that make Pooka recognizable, while simplifying the shading and details to fit into our 8×8 sprite editor. The same approach was used for the other characters and enemies.

For Fygar’s dragon monster sprite in the arcade version, there were too many details to fit into the 8x8 sprite. As a result, we took more inspiration from the simplified Atari version, as shown in the figure below. Similar to Pooka, Fygar also switches to a simplified stun sprite when hit by the harpoon, representing the adapted version of the original inflation mechanic.
![Fygar sprite comparison](FygarComparison.png)

While the original sprite contains more detailed shading, our version focuses on preserving the recognizable silhouette and bright green color. The figure below shows the rock obstacle from the arcade game and the simplified rock sprite used in our implementation.

![Rock sprite comparison](RockComparison.png)

Our main character, Taizo, shows perhaps the largest visual difference between the Atari and arcade versions. As seen in the screenshot of the Atari gameplay, Taizo’s figure is indistinguishable from the arcade version. As TIC-80 allows us to freely change the color palette, we aimed for our Taizo to emulate the arcade version. However, due to sprite size limitations, we simplified the design but kept the recognizable helmet, blue suit, and forward-facing harpoon.

![Taizo sprite comparison](TaizoComparison.png)

As we struggled to display the point value of a monster death in an arcade pop-up lettering style, we used the creative liberty to add in tombstones to signify the enemy monster’s deaths instead. This also provides visual feedback to the player that an enemy has been defeated.

![Monster grave sprite](Grave.png)

# Tile-Based Movement and Digging

One difficulty we encountered when implementing *Dig Dug* was the digging mechanic. In the arcade and Atari versions, Taizo moves in a continuous fashion with segments of dirt disappearing when “dug”. However, in TIC-80, the game map is composed of tiles rather than individual pixels. This means digging cannot simply erase pixels; instead, it must convert a dirt tile into an empty tile. Thus, in our remake, if the tile at Taizo’s location is dirt, it is replaced with an empty tile using mset.

This approach introduced an important design constraint: the player must move tile by tile for digging to function properly. If the player were allowed to move continuously across pixels, it would be difficult to determine which tile to remove, leading to laggy digging behavior.

We implemented this constrained grid-based movement by snapping the player’s position to the nearest tile using the following code:

`self.x = math.floor(self.x/8)*8 `

`self.y = math.floor(self.y/8)*8`

Although we sacrificed continuous movement, this reduced lag in the visuals and simplified harpoon implementation.

![Gameplay Demo](gameplay.gif)

# Rock Implementation and Changes
Most of the rock behavior is preserved in our remake. Rocks are implemented as independent objects that constantly scan the tile beneath them. If the tile below a rock becomes empty due to digging, the rock enters a falling state. While in this falling state, the rock continues to fall until it encounters a dirt tile or leaves the screen. During this falling state, if it collides with a monster, the monster is instantly killed, and the player receives a large score bonus. After a rock has fallen, it disappears from the game.

# Harpoon Implementation and Changes

Aside from the rocks falling, the harpoon is the primary method by which the player interacts with the enemy monsters. In the original game, enemies are inflated when hit by the harpoon until they eventually explode. This inflation feature, however, would require multiple animation stages and numerous complex sprites. Instead, we implemented a health point and stun system. When the player presses the attack button, the harpoon activates, and the harpoon sprite spawns one tile in front of the direction that Taizo is facing. The harpoon remains active for a short duration and checks for collisions with monsters.

As seen in the gameplay video above, when the harpoon hits the enemy:

* The monster becomes stunned for a short duration.
* The monster switches to its stunned sprite.
* The monster loses a health point.
* If the monster is out of health points, the monster dies.

This system preserves the rhythm of repeated attacks while keeping the implementation manageable.

# Other Implementations
In addition to the primary mechanics described above, several other gameplay elements were implemented to help recreate the overall structure of Dig Dug. These include simplified monster movement behavior and a basic level progression system.


In the original Dig Dug, enemies are sometimes able to phase through dirt walls in order to reach the player more quickly. In our remake, monsters are restricted to moving only through the tunnels that have already been dug and cannot pass through dirt tiles. This was partly due to the tile-based nature of the TIC-80 map system and partly to simplify the enemy movement logic. By keeping monsters inside the tunnels, the player’s digging decisions have a stronger impact on how enemies move through the map.


Another implementation involves the behavior of the final monster. In the original arcade game, when only one monster remains, it often attempts to flee the level rather than continue chasing the player. In our remake, we simplified this behavior so that the final monster continues to pursue the player until it is defeated. This allowed us to keep the enemy logic consistent and avoided implementing additional escape behavior.


Finally, we implemented a simple level progression system. When the player defeats all monsters on the screen, the game transitions to a win state and allows the player to continue to the next round. In the next round, a new set of monsters is spawned while the player retains their score and remaining lives. This creates the same multi-level structure of the original game, however, the map layout does remain the same throughout levels.


# Conclusion

Overall, we believe this project successfully recreated the core gameplay elements of Dig Dug within the constraints of the TIC-80 system. Even though we simplified many of the game’s features, we were able to maintain the spirit of the original game with Taizo digging and inflating the Pookas and Fygars. Throughout this process, we gained a lot of experience in the design tradeoffs designers must face when attempting to adapt classic game mechanics to a new platform. This process made us more thoughtful in regards to balancing what we creatively wanted to implement with what we could implement, and we spent a lot of time discussing which mechanics to simplify or redesign in order to keep the gameplay smooth.  In the end, we are overall proud of what we have accomplished, and have gained a greater appreciation for the challenges of designing games. 
