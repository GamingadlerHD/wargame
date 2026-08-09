import {
  Injectable,
  NotFoundException,
  ForbiddenException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Troop } from '../entities/troop.entity';
import { TroopBuildDetails } from '../entities/troopBuildDetails.entity';
import { Territory } from '../entities/territory.entity';
import { Game } from '../entities/game.entity';
import { Task } from '../entities/task.entity';
import { CreateBuildTaskDto } from './dto/createBuildTask.dto';
import { Player } from 'src/entities/player.entity';

@Injectable()
export class TroopService {
  constructor(
    @InjectRepository(Troop)
    private readonly troopRepo: Repository<Troop>,
    @InjectRepository(TroopBuildDetails)
    private readonly troopBuildDetailsRepo: Repository<TroopBuildDetails>,
    @InjectRepository(Territory)
    private readonly territoryRepo: Repository<Territory>,
    @InjectRepository(Game)
    private readonly gameRepo: Repository<Game>,
    @InjectRepository(Player)
    private readonly playerRepo: Repository<Player>,
    @InjectRepository(Task)
    private readonly taskRepo: Repository<Task>,
  ) {}

  /**
   * All troop types available in the game, derived from the game's mode.
   */
  async getAvailableTroopTypes(gameId: number): Promise<TroopBuildDetails[]> {
    const game = await this.gameRepo.findOne({
      where: { id: gameId },
      relations: ['mode'],
    });
    if (!game) {
      throw new NotFoundException(`Game ${gameId} not found`);
    }

    return this.troopBuildDetailsRepo
      .createQueryBuilder('buildDetails')
      .innerJoin('buildDetails.availableModes', 'mode')
      .where('mode.id = :modeId', { modeId: game.modeId })
      .getMany();
  }

  /**
   * All troops currently standing on a given field (territory), identified
   * by the game it belongs to and its geojson polygon id.
   */
  async getTroopsByGameAndPoligon(
    gameId: number,
    poligonId: string,
  ): Promise<Troop[]> {
    const territory = await this.territoryRepo.findOne({
      where: { gameId, jsonPoligonId: poligonId },
    });
    if (!territory) {
      throw new NotFoundException(
        `Territory with poligonId ${poligonId} not found in game ${gameId}`,
      );
    }

    return this.troopRepo.find({
      where: { territoryId: territory.id },
      relations: ['buildDetails', 'player'],
    });
  }

  /**
   * Creates a build task for an available troop type on a field the
   * requesting player owns. The troop itself does not exist yet - it
   * materializes once the task finishes (see TaskFinisherService).
   */
  async createBuildTask(
    dto: CreateBuildTaskDto,
    userId: number,
    gameId: number,
  ): Promise<Task> {
    const territory = await this.territoryRepo.findOne({
      where: { jsonPoligonId: dto.territoryId.toString(), gameId },
    });
    const player = await this.playerRepo.findOne({
      where: { userId, gameId },
    });

    if (!territory) {
      throw new NotFoundException(
        `Territory ${dto.territoryId} not found in game ${gameId}`,
      );
    }

    if (!player) {
      throw new NotFoundException(
        `Player ${userId} not found in game ${gameId}`,
      );
    }
    const isDefaultOwner = territory.defaultOwnerCountry === player.country;

    if (
      (territory.ownerId !== player.id && territory.ownerId) ||
      (!isDefaultOwner && territory.ownerId !== player.id)
    ) {
      throw new ForbiddenException(
        'Player does not own the field they are trying to build on',
      );
    }

    const troop = this.troopRepo.create({
      playerId: player.id,
      territory: territory,
      buildDetailsId: dto.troopBuildDetailsId,
    });

    this.troopRepo.save(troop);

    //mock return
    return this.taskRepo.create({
      gameId,
      playerId: player.id,
      territoryId: dto.territoryId,
      troopBuildDetailsId: dto.troopBuildDetailsId,
      finishTime: new Date(Date.now() + 10000),
    });
  }
}
