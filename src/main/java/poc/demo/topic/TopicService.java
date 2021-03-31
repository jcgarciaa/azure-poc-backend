package poc.demo.topic;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import javax.persistence.EntityNotFoundException;
import java.util.ArrayList;
import java.util.List;

@Service
public class TopicService {

	@Autowired
	private TopicRepository topicRepository;

	public List<Topic> getAllTopics() {
		List<Topic> courses = new ArrayList<>();
		topicRepository.findAll().forEach(courses::add);
		return courses;
	}

	public Topic getTopic(String id) {
		return topicRepository.findById(id).orElseThrow(() -> new EntityNotFoundException(id));
	}

	public void addTopic(Topic course) {
		topicRepository.save(course);
	}

	public void updateTopic(String id, Topic course) {
		topicRepository.save(course);
	}

	public void deleteTopic(String id) {
		topicRepository.deleteById(id);
	}
}
