import { Module } from '@nestjs/common';
import { AiController } from './ai.controller';
import { AiService } from './ai.service';
import { ContextModule } from './context/context.module';
import { ConversationsModule } from './conversations/conversations.module';
import { SuggestionsModule } from './suggestions/suggestions.module';
import { CycleModule } from '../cycle/cycle.module';
import { SymptomsModule } from '../symptoms/symptoms.module';

@Module({
  controllers: [AiController],
  providers: [AiService],
  imports: [ContextModule, ConversationsModule, SuggestionsModule, CycleModule, SymptomsModule]
})
export class AiModule {}
