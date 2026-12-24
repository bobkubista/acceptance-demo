package demo.e2e;

import static io.cucumber.junit.platform.engine.Constants.GLUE_PROPERTY_NAME;
import static io.cucumber.junit.platform.engine.Constants.PLUGIN_PROPERTY_NAME;

import org.junit.platform.suite.api.ConfigurationParameter;
import org.junit.platform.suite.api.IncludeEngines;
import org.junit.platform.suite.api.SelectClasspathResource;
import org.junit.platform.suite.api.Suite;

/**
 * All scenarios of acceptance-demo. The tag filter is in junit-platform.properties (@smoke); override
 * it with {@code -Dcucumber.filter.tags=...}. The target comes from {@code APP_URL}.
 */
@Suite
@IncludeEngines("cucumber")
@SelectClasspathResource("features")
@ConfigurationParameter(key = GLUE_PROPERTY_NAME, value = "demo.e2e")
@ConfigurationParameter(
    key = PLUGIN_PROPERTY_NAME,
    value =
        "pretty,summary,json:target/cucumber/cucumber.json,html:target/cucumber/cucumber.html,"
            + "demo.e2e.AtLeastOneScenarioPlugin")
class AcceptanceDemoE2EIT {}
