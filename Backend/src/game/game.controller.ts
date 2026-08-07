import {
  Controller,
  Get,
  Param,
  Post,
  Request,
  UseGuards,
} from '@nestjs/common';
import { PassportJwtAuthGuard } from '../auth/guards/passport-jwt.guard';
import { GameService } from './game.service';

@Controller('game')
export class GameController {
  constructor(private readonly gameService: GameService) {}

  /**
   * GET /game/modes/active
   * Returns all modes that are currently active.
   */
  @Get('modes/active')
  getActiveModes() {
    return this.gameService.getActiveModes();
  }

  /**
   * GET /game/me
   * Returns all games the authenticated user is playing in.
   */
  @Get('me')
  @UseGuards(PassportJwtAuthGuard)
  getUserGames(@Request() request) {
    return this.gameService.getUserGames(request.user.id);
  }

  /**
   * POST /game/:id/join
   * Joins the authenticated user to the game with the given id,
   * as long as it still has available space.
   */
  @Post(':id/join/:country')
  @UseGuards(PassportJwtAuthGuard)
  joinGame(
    @Param('id') id: string,
    @Param('country') country: string,
    @Request() request,
  ) {
    return this.gameService.joinGame(+id, request.user.userId, country);
  }

  /**
   * GET /game/joinable
   * Returns all games that still have available space for new players.
   */
  @Get('joinable')
  @UseGuards(PassportJwtAuthGuard)
  getJoinableGames(@Request() request) {
    return this.gameService.getJoinableGames(request.user.userId);
  }

  @Get(':id/available-countries')
  @UseGuards(PassportJwtAuthGuard)
  getSelectableCountries(@Param('id') id: string) {
    return this.gameService.getSelectableCountries(+id);
  }

  @Get('countries')
  @UseGuards(PassportJwtAuthGuard)
  getAllCountries() {
    return this.gameService.getAllCountries();
  }

  /**
   * GET /game/:id/territories
   * Returns all territories belonging to the given game.
   */
  @Get(':id/territories')
  @UseGuards(PassportJwtAuthGuard)
  getGameTerritories(@Param('id') id: string) {
    return this.gameService.getGameTerritories(+id);
  }

  @Post('create/game/:id')
  @UseGuards(PassportJwtAuthGuard)
  createGame(@Param('id') id: string) {
    return this.gameService.createGame(+id);
  }
}
