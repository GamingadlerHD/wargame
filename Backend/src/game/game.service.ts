import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Mode } from 'src/entities/mode.entity';
import { Game } from 'src/entities/game.entity';
import { Player } from 'src/entities/player.entity';
import { Territory } from 'src/entities/territory.entity';

@Injectable()
export class GameService {
  constructor(
    @InjectRepository(Mode)
    private readonly modeRepository: Repository<Mode>,
    @InjectRepository(Game)
    private readonly gameRepository: Repository<Game>,
    @InjectRepository(Player)
    private readonly playerRepository: Repository<Player>,
    @InjectRepository(Territory)
    private readonly territoryRepository: Repository<Territory>,
  ) {}

  /**
   * Returns all modes currently flagged as active.
   */
  async getActiveModes(): Promise<Mode[]> {
    return this.modeRepository.find({
      where: { isActive: true },
    });
  }

  /**
   * Returns all games a given user is participating in, resolved via
   * the Player join table (Player.userId -> User, Player.gameId -> Game).
   */
  async getUserGames(userId: number): Promise<Game[]> {
    const players = await this.playerRepository.find({
      where: { userId },
      relations: ['game', 'game.mode'],
    });

    return players.map((player) => player.game);
  }

  /**
   * Joins a user to a game, provided:
   *  - the game exists
   *  - the user is not already a player in that game
   *  - the game has not reached its mode's maxPlayers capacity
   */
  async joinGame(gameId: number, userId: number): Promise<Player> {
    const game = await this.gameRepository.findOne({
      where: { id: gameId },
      relations: ['mode', 'players'],
    });

    if (!game) {
      throw new NotFoundException(`Game with id ${gameId} not found`);
    }

    const existingPlayer = await this.playerRepository.findOne({
      where: { gameId, userId },
    });

    if (existingPlayer) {
      throw new BadRequestException('User is already a player in this game');
    }

    const currentPlayerCount = game.players?.length ?? 0;

    if (currentPlayerCount >= game.mode.maxPlayers) {
      throw new BadRequestException('Game is full, no available spaces');
    }

    const player = this.playerRepository.create({
      gameId,
      userId,
    });

    return this.playerRepository.save(player);
  }

  /**
   * Returns all games that still have available space to join,
   * i.e. current player count < mode.maxPlayers.
   */
  async getJoinableGames(): Promise<Game[]> {
    const games = await this.gameRepository.find({
      relations: ['mode', 'players'],
    });

    return games.filter(
      (game) => (game.players?.length ?? 0) < game.mode.maxPlayers,
    );
  }

  /**
   * Returns all territories belonging to a given game, including
   * their owner (Player) info.
   */
  async getGameTerritories(gameId: number): Promise<Territory[]> {
    const game = await this.gameRepository.findOne({ where: { id: gameId } });

    if (!game) {
      throw new NotFoundException(`Game with id ${gameId} not found`);
    }

    return this.territoryRepository.find({
      where: { gameId },
      relations: ['owner'],
    });
  }
}
