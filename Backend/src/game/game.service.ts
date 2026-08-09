import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { DataSource, Repository } from 'typeorm';
import { Mode } from 'src/entities/mode.entity';
import { Game } from 'src/entities/game.entity';
import { Player } from 'src/entities/player.entity';
import { Territory } from 'src/entities/territory.entity';
import { getPolygonIdToCountryMap } from 'src/utils/territoryExtractor';
import { join } from 'path/win32';
import { readFile } from 'fs/promises';
import { Country } from 'src/entities/country.entity';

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
    @InjectRepository(Country)
    private readonly countryRepository: Repository<Country>,
    private readonly dataSource: DataSource,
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

  async getAllCountries(): Promise<Country[]> {
    return this.countryRepository.find();
  }

  /**
   * Joins a user to a game, provided:
   *  - the game exists
   *  - the user is not already a player in that game
   *  - the game has not reached its mode's maxPlayers capacity
   */
  async joinGame(
    gameId: number,
    userId: number,
    country: string,
  ): Promise<Player> {
    return this.dataSource.transaction(async (transactionalEntityManager) => {
      const game = await transactionalEntityManager
        .createQueryBuilder(Game, 'game')
        .leftJoinAndSelect('game.mode', 'mode')
        .leftJoinAndSelect('game.players', 'players')
        .where('game.id = :gameId', { gameId })
        .setLock('pessimistic_write')
        .getOne();

      if (!game) {
        throw new NotFoundException(`Game with id ${gameId} not found`);
      }

      const existingPlayer = await this.playerRepository.findOne({
        where: { gameId, userId },
      });

      const existingCountry = await this.playerRepository.findOne({
        where: { gameId, country },
      });

      if (existingPlayer) {
        throw new BadRequestException('User is already a player in this game');
      }

      if (existingCountry) {
        throw new BadRequestException('Country is already taken in this game');
      }

      const currentPlayerCount = game.players?.length ?? 0;
      if (currentPlayerCount >= game.mode.maxPlayers) {
        throw new BadRequestException('Game is full, no available spaces');
      }

      const player = transactionalEntityManager.create(Player, {
        gameId,
        userId,
        country,
      });

      return transactionalEntityManager.save(Player, player);
    });
  }

  /**
   * Returns all games that still have available space to join,
   * i.e. current player count < mode.maxPlayers.
   */
  async getJoinableGames(userId: number): Promise<Game[]> {
    const games = await this.gameRepository.find({
      relations: ['mode', 'players'],
    });

    return games.filter(
      (game) =>
        (game.players?.length ?? 0) < game.mode.maxPlayers &&
        !game.players?.some((player) => player.userId === userId),
    );
  }

  async getSelectableCountries(gameId: number): Promise<string[]> {
    const game = await this.gameRepository.findOne({
      where: { id: gameId },
      relations: ['mode', 'players'],
    });

    if (!game) {
      throw new NotFoundException(`Game with id ${gameId} not found`);
    }

    const takenCountries = game.players?.map((player) => player.country) ?? [];
    const selectableCountries = game.mode.countries.filter(
      (country) => !takenCountries.includes(country),
    );

    return selectableCountries;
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

  async createGame(modeId: number): Promise<Game> {
    const mode = await this.modeRepository.findOne({ where: { id: modeId } });

    if (!mode) {
      throw new NotFoundException(`Mode with id ${modeId} not found`);
    }

    const game = this.gameRepository.create({
      modeId: mode.id,
      players: [],
      territories: [],
    });

    const file = join(process.cwd(), 'assets', mode.geoJsonUrl + '.geojson');
    const fileContents = JSON.parse(await readFile(file, 'utf8'));
    const map = getPolygonIdToCountryMap(fileContents);

    const saved = await this.gameRepository.save(game);

    const territoriesData = Object.keys(map).map((polygonId) => ({
      gameId: saved.id,
      ownerId: null,
      defaultOwnerCountry: map[polygonId],
      jsonPoligonId: polygonId,
    }));

    const chunkSize = 1000;
    for (let i = 0; i < territoriesData.length; i += chunkSize) {
      const chunk = territoriesData.slice(i, i + chunkSize);
      // .insert() ist deutlich schneller als .save() für große Mengen
      await this.territoryRepository.insert(chunk);
    }

    return this.gameRepository.save(saved);
  }
}
