package fu.tripsense.tripservice.expense.controller;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import fu.tripsense.tripservice.exception.GlobalExceptionHandler;
import fu.tripsense.tripservice.exception.TripServiceException;
import fu.tripsense.tripservice.expense.domain.SettlementOptimizer;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.ExpenseLedgerOverviewDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.MyLedgerSummaryDto;
import fu.tripsense.tripservice.expense.dto.ExpenseLedgerDtos.SettlementPlanDto;
import fu.tripsense.tripservice.expense.service.ExpenseLedgerService;
import fu.tripsense.tripservice.security.CurrentUserProvider;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.validation.beanvalidation.LocalValidatorFactoryBean;

@ExtendWith(MockitoExtension.class)
class ExpenseLedgerControllerTest {

  @Mock private ExpenseLedgerService expenseLedgerService;
  @Mock private CurrentUserProvider currentUserProvider;

  private MockMvc mockMvc;
  private UUID userId;
  private UUID tripId;

  @BeforeEach
  void setUp() {
    userId = UUID.randomUUID();
    tripId = UUID.randomUUID();

    LocalValidatorFactoryBean validator = new LocalValidatorFactoryBean();
    validator.afterPropertiesSet();

    mockMvc =
        MockMvcBuilders.standaloneSetup(
                new ExpenseLedgerController(expenseLedgerService, currentUserProvider))
            .setControllerAdvice(new GlobalExceptionHandler())
            .setValidator(validator)
            .build();
  }

  @Test
  @DisplayName("GET /expense-ledger returns 200 with overview envelope")
  void getLedgerOverviewReturnsEnvelope() throws Exception {
    when(currentUserProvider.userId()).thenReturn(userId);
    UUID pId = UUID.randomUUID();
    when(expenseLedgerService.getLedgerOverview(userId, tripId))
        .thenReturn(
            new ExpenseLedgerOverviewDto(
                5L,
                "VND",
                0,
                1_000L,
                true,
                1_700_000L,
                List.of(),
                List.of(),
                new SettlementPlanDto(SettlementOptimizer.Algorithm.EXACT_DP, List.of()),
                List.of(),
                new MyLedgerSummaryDto(pId, pId, 350_000L, 350_000L, true)));

    mockMvc
        .perform(get("/api/trips/{tripId}/expense-ledger", tripId))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.success").value(true))
        .andExpect(jsonPath("$.data.currency").value("VND"))
        .andExpect(jsonPath("$.data.transferRoundingMinor").value(1000))
        .andExpect(jsonPath("$.data.me.householdNetRoundedMinor").value(350000));
  }

  @Test
  @DisplayName("AC-6: POST /expenses/preview returns 422 EXPENSE_SPLIT_MISMATCH with differenceMinor details")
  void previewSplitMismatchReturns422WithDifferenceMinor() throws Exception {
    when(currentUserProvider.userId()).thenReturn(userId);
    when(expenseLedgerService.previewExpense(eq(userId), eq(tripId), any()))
        .thenThrow(
            new TripServiceException(
                "EXPENSE_SPLIT_MISMATCH",
                "Split mismatch",
                HttpStatus.UNPROCESSABLE_ENTITY,
                Map.of("differenceMinor", 50_000L)));

    UUID payerId = UUID.randomUUID();
    String body =
        """
        {
          "title": "Bữa tối",
          "category": "FOOD",
          "amountMinor": 200000,
          "visibility": "GROUP",
          "payerParticipantId": "%s",
          "splitMethod": "EXACT",
          "shares": [{"participantId": "%s", "amountMinor": 150000}]
        }
        """
            .formatted(payerId, payerId);

    mockMvc
        .perform(
            post("/api/trips/{tripId}/expenses/preview", tripId)
                .contentType(MediaType.APPLICATION_JSON)
                .content(body))
        .andExpect(status().isUnprocessableEntity())
        .andExpect(jsonPath("$.code").value("EXPENSE_SPLIT_MISMATCH"))
        .andExpect(jsonPath("$.details.differenceMinor").value(50000));
  }
}
