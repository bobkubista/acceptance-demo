package demo.e2e;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import io.cucumber.java.en.Then;
import io.cucumber.java.en.When;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;

/** Plain HTTP, no browser: the page has no behaviour to drive (ADR-0001). */
public class HomePageSteps {

  private final HttpClient client =
      HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();
  private HttpResponse<String> response;

  @When("a visitor requests the home page")
  public void aVisitorRequestsTheHomePage() throws IOException, InterruptedException {
    response =
        client.send(
            HttpRequest.newBuilder(baseUrl().resolve("/"))
                .timeout(Duration.ofSeconds(10))
                .GET()
                .build(),
            HttpResponse.BodyHandlers.ofString());
  }

  @Then("the page says {string}")
  public void thePageSays(String text) {
    assertEquals(200, response.statusCode());
    assertTrue(response.body().contains(text), "page does not contain '" + text + "'");
  }

  /** {@code APP_URL} env, or the {@code app.url} system property; never a default host. */
  static URI baseUrl() {
    String url = System.getProperty("app.url", System.getenv("APP_URL"));
    if (url == null || url.isBlank()) {
      throw new IllegalStateException("set APP_URL (or -Dapp.url) to the deployed app's base URL");
    }
    return URI.create(url.endsWith("/") ? url : url + "/");
  }
}
