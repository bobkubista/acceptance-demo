package demo.e2e;

import io.cucumber.plugin.ConcurrentEventListener;
import io.cucumber.plugin.event.EventPublisher;
import io.cucumber.plugin.event.TestCaseFinished;
import io.cucumber.plugin.event.TestRunFinished;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * Fails the run when no scenario was executed: a tag filter that matches nothing must not be a green
 * build.
 */
public class AtLeastOneScenarioPlugin implements ConcurrentEventListener {

  private final AtomicInteger executed = new AtomicInteger();

  @Override
  public void setEventPublisher(EventPublisher publisher) {
    publisher.registerHandlerFor(TestCaseFinished.class, event -> executed.incrementAndGet());
    publisher.registerHandlerFor(TestRunFinished.class, event -> check());
  }

  private void check() {
    if (executed.get() == 0) {
      throw new IllegalStateException(
          "No scenario was executed: check the tag filter (cucumber.filter.tags)");
    }
  }
}
